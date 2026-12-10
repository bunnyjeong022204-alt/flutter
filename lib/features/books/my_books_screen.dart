import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/diary.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../services/sound_service.dart';
import '../../widgets/paper_page.dart';
import '../preview/story_preview_screen.dart';
import 'book_cover.dart';
import 'diary_book_screen.dart';
import 'diary_settings_screen.dart';
import '../../services/analytics.dart';

/// 다이어리 홈: 한 권의 다이어리 표지와 만들다 만 페이지.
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

  /// 다이어리 한 권을 펼친다. 책을 닫고 돌아올 때 끝난다.
  Future<void> _open(BuildContext context, Diary diary) {
    Analytics.bookOpened();
    final kind = library.diaryCover;
    return Navigator.push<void>(
      context,
      BookOpeningRoute(
        kind: kind,
        label: Library.labelOf(diary),
        builder: (_) => DiaryBookScreen(
          library: library,
          aiService: aiService,
          diaryId: diary.id,
        ),
      ),
    );
  }

  static const addLabel = '새 다이어리 만들기';
  static const addNote =
      '빈 다이어리로 시작하고 챕터는 꺼져 있어요. 시작일과 완성 기준은 설정에서 나중에 정할 수 있어요. 지금까지의 기록은 원래 다이어리에 그대로 있어요.';
  static const createLabel = '만들기';
  static const nameLabel = '다이어리 이름';
  static const newDiaryLabel = '새 다이어리';

  /// 플러스를 누르면 새 다이어리를 만들지 묻고 이름을 정한다(기본값 ‘다이어리’, 2026-12-10 사용자 결정).
  /// 새 다이어리는 목록 맨 아래(플러스 바로 위)에 붙는다.
  Future<void> _create(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _CreateDiaryDialog(
        // 이미 ‘다이어리’라는 이름이 있으면 ‘새 다이어리’로 제안한다(2026-12-10 사용자 결정).
        defaultName:
            library.diaries.any(
              (d) => Library.labelOf(d) == Library.defaultDiaryLabel,
            )
            ? newDiaryLabel
            : Library.defaultDiaryLabel,
      ),
    );
    if (name == null || !context.mounted) return;
    final made = await library.createDiary(name: name);
    if (!context.mounted) return;
    showNotice(
      context,
      made == null
          ? '다이어리를 만들지 못했어요.'
          : '「${Library.labelOf(made)}」 다이어리를 만들었어요.',
    );
  }

  /// 다이어리 목록. 저장된 순서대로 놓고, 플러스는 언제나 맨 아래에 둔다.
  Widget _diaryList(BuildContext context) {
    final diaries = library.diaries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, diary) in diaries.indexed)
          Padding(
            key: ValueKey('diary-${diary.id}'),
            padding: const EdgeInsets.only(top: 14),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: FloatingBook(
                  kind: library.diaryCover,
                  label: Library.labelOf(diary),
                  // 이 다이어리의 기록만 센다.
                  records: library.recordsIn(diary.id),
                  phase: i * 0.37,
                  // 여러 권이 쌓이면 조금 작게 둔다.
                  coverHeight: diaries.length > 1
                      ? 150
                      : FloatingBook.photoHeight,
                  onOpen: () => _open(context, diary),
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        Center(
          child: Semantics(
            button: true,
            label: addLabel,
            excludeSemantics: true,
            child: IconButton.outlined(
              key: const ValueKey('add-diary'),
              tooltip: addLabel,
              iconSize: 28,
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              color: NCColors.cocoaBrown,
              onPressed: () => _create(context),
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  void _resume(BuildContext context, CallDraft draft) {
    Analytics.draftResumed();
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

  /// 다이어리 화면 맨 위의 문구(2026-12-04 사용자 요청).
  static const chapterLine = '나의 챕터를 완성해요';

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
                const SizedBox(height: 10),
                const Text(
                  chapterLine,
                  textAlign: TextAlign.center,
                  style: NCBookText.title,
                ),
                // 새 기록 시작은 문구 바로 아래에 둔다(2026-12-04 사용자 요청).
                if (onStartRecord case final start?) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: FilledButton.icon(
                      onPressed: start,
                      icon: const Icon(Icons.edit_note_rounded, size: 20),
                      label: const Text(startLabel),
                    ),
                  ),
                ],
                // 다이어리들이 떠 있다. 누르면 펼쳐진다. 플러스는 목록 맨 아래(2026-12-10 사용자 요청).
                _diaryList(context),
                // 만들다 만 페이지는 책 아래에 둔다. 많아져도 책이 밀려나지 않는다.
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
            // 이 대화를 저장할 다이어리.
            Text(
              '저장할 다이어리: ${Library.labelOf(library.diaryById(draft.diaryId ?? '') ?? library.diaryById(library.defaultDiaryId)!)}',
              style: NCBookText.small,
            ),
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

/// 새 다이어리 만들기: 만들지 확인하며 이름을 정한다. 만들면 이름, 취소하면 null.
class _CreateDiaryDialog extends StatefulWidget {
  const _CreateDiaryDialog({required this.defaultName});

  /// 이름 칸에 처음 넣어 두는 이름. 비워 두고 만들어도 이 이름이 된다.
  final String defaultName;

  @override
  State<_CreateDiaryDialog> createState() => _CreateDiaryDialogState();
}

class _CreateDiaryDialogState extends State<_CreateDiaryDialog> {
  late final _name = TextEditingController(text: widget.defaultName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(MyBooksScreen.addLabel),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('new-diary-name'),
            controller: _name,
            autofocus: true,
            maxLength: DiarySettingsScreen.maxLabelLength,
            decoration: const InputDecoration(
              labelText: MyBooksScreen.nameLabel,
              hintText: '비워 두면 기본 이름이에요',
            ),
          ),
          const Text(MyBooksScreen.addNote, style: NCBookText.small),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _name.text.trim().isEmpty ? widget.defaultName : _name.text,
          ),
          child: const Text(MyBooksScreen.createLabel),
        ),
      ],
    );
  }
}
