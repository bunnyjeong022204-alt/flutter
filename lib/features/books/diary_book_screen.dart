import 'package:material_ui/material_ui.dart';

import '../../app/theme/typography.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../widgets/paper_page.dart';
import 'book_cover.dart';
import 'book_viewer.dart';
import 'journal_editor_screen.dart';
import 'journal_sheet.dart';
import 'page_actions.dart';

/// 일지: 날짜마다 한 쪽의 줄 노트. 글과 하루 한 장의 사진, 손글씨·형광펜이 함께 있다.
class DiaryBookScreen extends StatelessWidget {
  const DiaryBookScreen({
    super.key,
    required this.library,
    required this.aiService,
  });

  static const editLabel = '글 수정';
  static const decorateLabel = JournalEditorScreen.title;
  static const deleteLabel = '페이지 삭제';

  final Library library;
  final AiService aiService;

  Future<void> _delete(BuildContext context, DailyRecord record) async {
    final ok = await confirmAction(
      context,
      message:
          '「${record.page.title}」 기록을 지울까요? 글과 그림, 대화, 사진이 일지와 그림에서 모두 사라지고 되돌릴 수 없어요.',
      action: '삭제',
      danger: true,
    );
    if (!ok) return;
    final deleted = await library.delete(record.id);
    if (context.mounted) {
      showNotice(context, deleted ? '페이지를 지웠어요.' : '지우지 못했어요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 일지·그림 화면의 글자는 에이투지체로 쓴다.
    return A2zScope(
      child: BookViewer(
        library: library,
        kind: BookKind.diary,
        pageBuilder: (pageContext, record, number, total) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 설정에 따라 사용자의 원문 또는 AI 정리글을 보여 준다. 글은 사진 둘레를 피해 흐른다.
            JournalSheet(
              date: koreanDate(record.date),
              title: library.journalShowsOriginal ? null : record.page.title,
              text: library.journalShowsOriginal
                  ? record.originalText
                  : record.page.body,
              layout: record.journal,
              photo: library.photoFor(record.id),
              number: number,
            ),
            const SizedBox(height: 6),
            const SizedBox(height: 4),
            // 조작 단추는 책과 같은 가운데선에 둔다.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => editRecord(
                    context,
                    library: library,
                    aiService: aiService,
                    recordId: record.id,
                  ),
                  child: const Text(editLabel),
                ),
                TextButton(
                  onPressed: () => Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          JournalEditorScreen(library: library, record: record),
                    ),
                  ),
                  child: const Text(decorateLabel),
                ),
                TextButton(
                  onPressed: () => _delete(context, record),
                  child: const Text(deleteLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
