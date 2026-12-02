import 'package:material_ui/material_ui.dart';

import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../widgets/open_book.dart';
import '../../widgets/paper_page.dart';
import 'book_cover.dart';
import 'book_viewer.dart';
import 'page_actions.dart';

/// 글 중심의 책. 펼치면 왼쪽에 날짜와 제목, 오른쪽에 본문이 있다.
class DiaryBookScreen extends StatelessWidget {
  const DiaryBookScreen({
    super.key,
    required this.library,
    required this.aiService,
  });

  static const editLabel = '글 수정';
  static const deleteLabel = '페이지 삭제';

  final Library library;
  final AiService aiService;

  Future<void> _delete(BuildContext context, DailyRecord record) async {
    final ok = await confirmAction(
      context,
      message: '「${record.page.title}」 페이지를 지울까요? 글과 그림, 대화가 두 책에서 모두 사라져요.',
      action: '삭제',
    );
    if (!ok) return;
    final deleted = await library.delete(record.id);
    if (context.mounted) {
      showNotice(context, deleted ? '페이지를 지웠어요.' : '지우지 못했어요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BookViewer(
      library: library,
      kind: BookKind.diary,
      pageBuilder: (pageContext, record, number, total) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DiarySpread(
            month: '${record.date.year}년 ${record.date.month}월',
            date: koreanDate(record.date),
            title: record.page.title,
            body: record.page.body,
            number: number,
          ),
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
                onPressed: () => _delete(context, record),
                child: const Text(deleteLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
