import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/typography.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../widgets/paper_page.dart';
import '../../widgets/picture_download_button.dart';
import 'book_viewer.dart';
import 'diary_page.dart';
import 'journal_editor_screen.dart';
import 'page_actions.dart';

/// 다이어리: 날짜마다 한 쪽. 날짜, 그 날의 털실·자수 그림(위에 크게), 줄 노트의 글(아래)이
/// 한 장의 종이에 이어진다(2026-12-04 사용자 요청). 그림을 누르면 크게 볼 수 있다.
class DiaryBookScreen extends StatelessWidget {
  const DiaryBookScreen({
    super.key,
    required this.library,
    required this.aiService,
  });

  static const editLabel = '글 수정';
  static const decorateLabel = JournalEditorScreen.title;
  static const redrawLabel = '그림 다시 만들기';
  static const deleteLabel = '페이지 삭제';

  final Library library;
  final AiService aiService;

  Future<void> _delete(BuildContext context, DailyRecord record) async {
    final ok = await confirmAction(
      context,
      message:
          '「${record.page.title}」 기록을 지울까요? 글과 그림, 대화, 사진, 꾸밈이 다이어리에서 모두 사라지고 되돌릴 수 없어요.',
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
    // 다이어리의 글자는 에이투지체로 쓴다.
    return A2zScope(
      child: BookViewer(
        library: library,
        kind: library.diaryCover,
        pageBuilder: (pageContext, record, number, total) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 한 장의 종이 위에 날짜, 그림(크게), 글이 위에서 아래로 이어진다.
            DiaryPage(
              record: record,
              photo: library.photoFor(record.id),
              showsOriginal: library.journalShowsOriginal,
              number: number,
              onOpenPicture: () => showPictureZoom(
                context,
                record: record,
                photo: library.photoFor(record.id),
              ),
            ),
            const SizedBox(height: 8),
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
            // 자유 요청 가운데 그리지 못한 것은 조용히 버리지 않고 알린다.
            if (record.page.scene.unmet.isNotEmpty)
              Padding(
                key: const ValueKey('diary-wish-unmet'),
                padding: const EdgeInsets.fromLTRB(8, 2, 8, 2),
                child: Text(
                  wishUnmetText(record.page.scene.unmet),
                  textAlign: TextAlign.center,
                  style: NCBookText.small.copyWith(
                    color: NCColors.cherryBurgundy,
                  ),
                ),
              ),
            // 날짜·그림·꾸밈·글이 담긴 쪽 전체를 한 장의 그림으로 내려받는다.
            Center(
              child: PictureDownloadButton(
                record: () => library.recordById(record.id) ?? record,
                photo: library.photoFor(record.id),
                showsOriginal: library.journalShowsOriginal,
                number: number,
              ),
            ),
            // 조작 단추는 책과 같은 가운데선에 둔다.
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
                  onPressed: () => Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => JournalEditorScreen(
                        library: library,
                        record: library.recordById(record.id) ?? record,
                      ),
                    ),
                  ),
                  child: const Text(decorateLabel),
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
