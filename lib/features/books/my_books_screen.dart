import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../services/sound_service.dart';
import '../../widgets/paper_page.dart';
import '../preview/story_preview_screen.dart';
import 'book_cover.dart';
import 'diary_book_screen.dart';
import 'diary_settings_screen.dart';
import 'picture_book_screen.dart';

/// 내 책: 두 권의 표지, 만들다 만 페이지, 데이터 지우기.
class MyBooksScreen extends StatelessWidget {
  const MyBooksScreen({
    super.key,
    required this.library,
    required this.aiService,
    this.onStartRecord,
    this.sound,
  });

  static const screenTitle = '다이어리';
  static const resumeLabel = '이어서 만들기';
  static const discardLabel = '버리기';
  static const startLabel = '새 기록 시작';
  static const notPersistentNote = '이 환경에서는 저장할 수 없어서, 앱을 닫으면 사라져요.';

  final Library library;
  final AiService aiService;

  /// 다이어리에서 바로 새 대화를 시작한다. 없으면 단추를 보이지 않는다.
  final VoidCallback? onStartRecord;

  /// 설정의 효과음 스위치가 바꿀 소리.
  final SoundController? sound;

  static PageRoute<void> route(
    Library library,
    AiService aiService, {
    VoidCallback? onStartRecord,
    SoundController? sound,
    bool fadeIn = false,
  }) {
    Widget build(BuildContext _) => MyBooksScreen(
      library: library,
      aiService: aiService,
      onStartRecord: onStartRecord,
      sound: sound,
    );
    if (!fadeIn) return MaterialPageRoute(builder: build);
    // 대화창의 사람에게 다가간 끝에서 다이어리가 떠오른다.
    return PageRouteBuilder(
      pageBuilder: (context, _, _) => build(context),
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (context, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );
  }

  /// 책을 펼친다. 책을 닫고 돌아올 때 끝난다.
  Future<void> _open(BuildContext context, BookKind kind) {
    return Navigator.push<void>(
      context,
      BookOpeningRoute(
        kind: kind,
        label: viewLabel(library, kind),
        builder: (_) => switch (kind) {
          BookKind.diary => DiaryBookScreen(
            library: library,
            aiService: aiService,
          ),
          BookKind.pictures => PictureBookScreen(
            library: library,
            aiService: aiService,
          ),
        },
      ),
    );
  }

  void _resume(BuildContext context, CallDraft draft) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (preview) => StoryPreviewScreen(
          aiService: aiService,
          library: library,
          draft: draft,
          onLeave: () => Navigator.pop(preview),
          onSaved: (notice) {
            Navigator.pop(preview);
            showNotice(context, notice);
          },
        ),
      ),
    );
  }

  static const savedNotice = StoryPreviewScreen.savedNotice;

  @override
  Widget build(BuildContext context) {
    return BookScaffold(
      title: screenTitle,
      backLabel: '오프닝으로',
      onBack: () => Navigator.pop(context),
      // 설정은 다이어리 안에 있다.
      action: IconButton(
        tooltip: DiarySettingsScreen.title,
        onPressed: () => Navigator.push(
          context,
          DiarySettingsScreen.route(library, sound: sound),
        ),
        icon: const Icon(Icons.settings_outlined),
        color: NCColors.cocoaBrown,
      ),
      child: ListenableBuilder(
        listenable: library,
        builder: (context, _) {
          final records = library.records;
          final drafts = [
            for (final draft in library.drafts)
              if (draft.hasStory) draft,
          ];
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              BookScaffold.edge,
              12,
              BookScaffold.edge,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 두 권의 다이어리가 떠 있다. 누르면 펼쳐진다.
                // 같은 너비의 두 칸에 나란히 두어 가운데선과 제목 줄을 맞춘다.
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (i, kind) in BookKind.values.indexed) ...[
                            if (i > 0) const SizedBox(width: 16),
                            Expanded(
                              child: FloatingBook(
                                kind: kind,
                                label: viewLabel(library, kind),
                                records: records,
                                phase: i * 0.43,
                                onOpen: () => _open(context, kind),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (onStartRecord case final start?) ...[
                  Center(
                    child: FilledButton.icon(
                      onPressed: start,
                      icon: const Icon(Icons.edit_note_rounded, size: 20),
                      label: const Text(startLabel),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                // 만들다 만 페이지는 두 권 아래에 둔다. 많아져도 책이 밀려나지 않는다.
                if (drafts.isNotEmpty) ...[
                  for (final draft in drafts) _buildDraft(context, draft),
                  const SizedBox(height: 12),
                ],
                // 저장 방식 안내와 모든 기록 삭제는 설정에 있다.
                if (!library.persistent)
                  Text(
                    notPersistentNote,
                    style: NCBookText.small.copyWith(
                      color: NCColors.cherryBurgundy,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDraft(BuildContext context, CallDraft draft) {
    final said = draft.messages.where((m) => m.role.name == 'user').first.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PaperPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('만들다 만 페이지', style: NCBookText.small),
            Text(koreanDate(draft.startedAt), style: NCBookText.small),
            const SizedBox(height: 6),
            Text(
              draft.page?.title ?? said,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: NCBookText.body,
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: () => _resume(context, draft),
                  child: const Text(resumeLabel),
                ),
                TextButton(
                  onPressed: () async {
                    final ok = await confirmAction(
                      context,
                      message: '이 대화 내용을 지울까요? 되돌릴 수 없어요.',
                      action: discardLabel,
                      danger: true,
                    );
                    if (ok) await library.removeDraft(draft.sessionId);
                  },
                  child: const Text(discardLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
