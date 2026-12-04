import 'package:material_ui/material_ui.dart';

import '../../app/theme/typography.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../widgets/open_book.dart';
import '../../widgets/paper_page.dart';
import '../../widgets/picture_download_button.dart';
import 'book_cover.dart';
import 'book_viewer.dart';
import 'page_actions.dart';

/// 그림 중심의 책. 펼치면 하루의 장면이 두 쪽에 걸쳐 있다.
/// 글 보기와 화풍은 페이지마다 따로 고른다.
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
    // 일지·그림 화면의 글자는 에이투지체로 쓴다.
    return A2zScope(
      child: BookViewer(
        library: library,
        kind: BookKind.pictures,
        pageBuilder: (pageContext, record, number, total) {
          final showText = library.showTextFor(record.id);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      koreanDate(record.date),
                      style: NCBookText.small,
                    ),
                  ),
                  // 쪽수는 아래 넘김 단추 사이에 한 번만 보인다.
                  // 글은 숨길 뿐 지우지 않는다. 이 페이지만 바뀐다.
                  MergeSemantics(
                    child: Row(
                      children: [
                        const Text(textToggleLabel, style: NCBookText.small),
                        Switch(
                          value: showText,
                          onChanged: (value) =>
                              library.setShowText(record.id, value),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              PictureSpread(
                scene: record.page.scene,
                seed: record.page.seed,
                style: record.page.style,
                showText: showText,
                title: record.page.title,
                body: record.page.body,
                label: showText
                    ? '${record.page.title} ${record.page.style.label} 그림'
                    : '${record.page.style.label} 그림',
              ),
              // 지금 보이는 그림(고른 화풍)을 이 기기에 내려받는다.
              Center(
                child: PictureDownloadButton(
                  scene: record.page.scene,
                  seed: record.page.seed,
                  style: record.page.style,
                  date: record.date,
                ),
              ),
              Center(
                child: StyleSwitch(
                  value: record.page.style,
                  onChanged: (style) => setPageStyle(
                    context,
                    library: library,
                    recordId: record.id,
                    style: style,
                  ),
                ),
              ),
              if (showText)
                Wrap(
                  alignment: WrapAlignment.center,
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
          );
        },
      ),
    );
  }
}

/// 털실 / 자수 중 이 페이지의 화풍을 고른다.
class StyleSwitch extends StatelessWidget {
  const StyleSwitch({super.key, required this.value, required this.onChanged});

  final PictureStyle value;
  final ValueChanged<PictureStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<PictureStyle>(
      showSelectedIcon: false,
      segments: [
        for (final style in PictureStyle.values)
          ButtonSegment(value: style, label: Text(style.label)),
      ],
      selected: {value},
      onSelectionChanged: (picked) => onChanged(picked.first),
    );
  }
}
