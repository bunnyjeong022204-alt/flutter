import 'package:material_ui/material_ui.dart';

import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../widgets/open_book.dart';
import '../../widgets/paper_page.dart';
import 'book_cover.dart';
import 'book_viewer.dart';
import 'page_actions.dart';

/// 그림 중심의 책. 펼치면 하루의 장면이 두 쪽에 걸쳐 있다.
/// 글을 켜고 끌 수 있고, 켠 상태에서 고칠 수 있다.
class PictureBookScreen extends StatelessWidget {
  const PictureBookScreen({
    super.key,
    required this.library,
    required this.aiService,
  });

  static const textToggleLabel = '글 보기';
  static const editLabel = '글 수정';
  static const redrawLabel = '그림 다시 만들기';

  final Library library;
  final AiService aiService;

  @override
  Widget build(BuildContext context) {
    return BookViewer(
      library: library,
      kind: BookKind.pictures,
      action: ListenableBuilder(
        listenable: library,
        builder: (context, _) => MergeSemantics(
          child: Row(
            children: [
              const Text(textToggleLabel, style: NCBookText.body),
              const SizedBox(width: 4),
              Switch(value: library.showText, onChanged: library.setShowText),
            ],
          ),
        ),
      ),
      pageBuilder: (pageContext, record, number, total) {
        final showText = library.showText;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(koreanDate(record.date), style: NCBookText.small),
                ),
                Text('$number / $total', style: NCBookText.small),
              ],
            ),
            const SizedBox(height: 8),
            // 글은 숨길 뿐 지우지 않는다.
            PictureSpread(
              scene: record.page.scene,
              seed: record.page.seed,
              showText: showText,
              title: record.page.title,
              body: record.page.body,
              label: showText ? '${record.page.title} 실뜨기 그림' : '실뜨기 그림',
            ),
            if (showText) ...[
              const SizedBox(height: 4),
              Wrap(
                alignment: WrapAlignment.end,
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
                    onPressed: () => redrawRecord(
                      context,
                      library: library,
                      aiService: aiService,
                      recordId: record.id,
                    ),
                    child: const Text(redrawLabel),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
