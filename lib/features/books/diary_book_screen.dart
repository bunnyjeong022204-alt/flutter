import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';

import '../../app/theme/typography.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../widgets/open_book.dart';
import '../../widgets/paper_page.dart';
import '../../widgets/picture_download_button.dart';
import 'book_viewer.dart';
import 'journal_editor_screen.dart';
import 'journal_sheet.dart';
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
            // 원본 그림(고른 화풍)을 이 기기에 내려받는다. 꾸밈은 담지 않는다.
            Center(
              child: PictureDownloadButton(
                scene: record.page.scene,
                seed: record.page.seed,
                style: record.page.style,
                date: record.date,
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

/// 다이어리 한 쪽: 날짜 → 그림 → 그림 한 장 안내 → 줄 노트의 글.
/// 글 쪽의 사진·손글씨 자리는 예전과 같은 좌표로 그린다(날짜만 위로 옮겼다).
class DiaryPage extends StatelessWidget {
  const DiaryPage({
    super.key,
    required this.record,
    required this.photo,
    required this.showsOriginal,
    this.number,
    this.onOpenPicture,
  });

  /// 날짜마다 그림은 한 장이다. 사진 스티커는 그림 장수에 들지 않는다.
  static const onePictureNote = '그림은 하루에 한 장만 저장할 수 있어요';
  static const openPictureLabel = '그림 크게 보기';

  final DailyRecord record;
  final Uint8List? photo;
  final bool showsOriginal;
  final int? number;
  final VoidCallback? onOpenPicture;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final picture = PictureSpread(
          scene: record.page.scene,
          seed: record.page.seed,
          style: record.page.style,
          label: '${record.page.title} ${record.page.style.label} 그림',
          // 꾸밈은 그림 위에 따로 얹고 그림 자체는 그대로다.
          overlay: record.pictureDecor.isEmpty
              ? null
              : PictureDecorLayer(decor: record.pictureDecor, photo: photo),
        );
        return DecoratedBox(
          decoration: JournalSheet.paperDecoration,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    JournalSheet.margin * w,
                    0.045 * w,
                    JournalSheet.margin * w,
                    0.03 * w,
                  ),
                  child: Text(
                    koreanDate(record.date),
                    style: JournalSheet.dateStyle(w),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 0.03 * w),
                  child: onOpenPicture == null
                      ? picture
                      : Semantics(
                          button: true,
                          label: openPictureLabel,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onOpenPicture,
                            child: MouseRegion(
                              cursor: SystemMouseCursors.zoomIn,
                              child: picture,
                            ),
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    onePictureNote,
                    textAlign: TextAlign.center,
                    style: NCBookText.small.copyWith(color: NCColors.mutedInk),
                  ),
                ),
                // 설정에 따라 사용자의 원문 또는 AI 정리글. 글은 사진 둘레를 피해 흐른다.
                JournalSheet(
                  date: koreanDate(record.date),
                  title: showsOriginal ? null : record.page.title,
                  text: showsOriginal ? record.originalText : record.page.body,
                  layout: record.journal,
                  photo: photo,
                  number: number,
                  framed: false,
                  showDate: false,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 그림을 화면 가득 크게 본다. 두 손가락(또는 휠)으로 더 키우고 끌어 옮길 수 있다.
/// 닫기 단추나 뒤로 가기로 원래 쪽으로 돌아간다.
Future<void> showPictureZoom(
  BuildContext context, {
  required DailyRecord record,
  Uint8List? photo,
}) => Navigator.push<void>(
  context,
  PageRouteBuilder(
    opaque: false,
    barrierColor: const Color(0xE6151215),
    barrierDismissible: true,
    barrierLabel: PictureZoomScreen.closeLabel,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) => PictureZoomScreen(record: record, photo: photo),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  ),
);

class PictureZoomScreen extends StatelessWidget {
  const PictureZoomScreen({super.key, required this.record, this.photo});

  static const closeLabel = '닫기';

  final DailyRecord record;
  final Uint8List? photo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: PictureSpread(
                      scene: record.page.scene,
                      seed: record.page.seed,
                      style: record.page.style,
                      label:
                          '${record.page.title} ${record.page.style.label} 그림 크게 보기',
                      overlay: record.pictureDecor.isEmpty
                          ? null
                          : PictureDecorLayer(
                              decor: record.pictureDecor,
                              photo: photo,
                            ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                tooltip: closeLabel,
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xCCFFFDF8),
                  foregroundColor: NCColors.cocoaBrown,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
