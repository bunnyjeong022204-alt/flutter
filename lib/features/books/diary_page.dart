import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/story.dart';
import '../../widgets/open_book.dart';
import '../../widgets/paper_page.dart';
import '../stitch/scene_composer.dart' show sceneSize;
import 'journal_sheet.dart';

/// 다이어리 한 쪽의 자리 계산. 모든 값은 쪽 너비를 1로 잰 비율이다.
///
/// 위에서부터 날짜 줄 → 그림(쪽 너비 가득) → 줄 노트의 글. 쪽 전체에 얹는 꾸밈
/// ([DailyRecord.pageDecor])은 이 좌표를 쓴다. 예전에 글 쪽([DailyRecord.journal])과
/// 그림([DailyRecord.pictureDecor])에 따로 저장한 꾸밈도 여기서 쪽 좌표로 바꿔 같은 자리에 그린다.
class PageGeometry {
  const PageGeometry(this.width);

  /// 쪽의 실제 너비(픽셀).
  final double width;

  /// 날짜 줄의 높이.
  static const dateBand = 0.10;

  /// 그림 좌우 여백.
  static const side = 0.03;

  /// 그림과 글 사이.
  static const gap = 0.015;

  /// 글 종이 안에서 첫 줄이 놓이는 높이. 날짜를 종이 위로 옮겨서 예전(0.17)보다 작다.
  static const sheetTop = 0.05;

  /// 글이 짧을 때 글 종이의 최소 높이. 빈 줄이 길게 늘어나지 않게 몇 줄만 둔다.
  static const sheetMinHeight = 0.42;

  /// 펼친 책 그림의 위아래 고정 여백(픽셀, [OpenBook]).
  static const _bookTopPx = 2.0;
  static const _bookBottomPx = 10.0;

  double get pictureLeft => side;
  double get pictureWidth => 1 - side * 2;

  /// 그림(장면) 칸의 높이.
  double get pictureHeight => pictureWidth * sceneSize.height / sceneSize.width;

  /// 그림(장면) 칸의 위쪽.
  double get pictureTop => dateBand + _bookTopPx / width;

  /// 펼친 책 전체(여백 포함)의 높이(픽셀).
  double get pictureBoxPx => pictureHeight * width + _bookTopPx + _bookBottomPx;

  /// 글 종이가 시작하는 높이.
  double get textTop => dateBand + pictureBoxPx / width + gap;

  /// 그림 칸의 자리(쪽 좌표).
  Rect get pictureRect =>
      Rect.fromLTWH(pictureLeft, pictureTop, pictureWidth, pictureHeight);

  // ── 예전 꾸밈을 쪽 좌표로 ──

  /// 예전 글 쪽 좌표(종이 맨 위 0, 첫 줄 0.17)를 쪽 좌표로.
  ({double x, double y}) fromSheet(({double x, double y}) p) =>
      (x: p.x, y: textTop + sheetTop + (p.y - JournalSheet.defaultTop));

  /// 예전 그림 좌표(그림 칸 너비 1)를 쪽 좌표로.
  ({double x, double y}) fromPicture(({double x, double y}) p) =>
      (x: pictureLeft + p.x * pictureWidth, y: pictureTop + p.y * pictureWidth);

  PhotoPlacement photoFromSheet(PhotoPlacement p) {
    final at = fromSheet((x: p.x, y: p.y));
    return PhotoPlacement(
      x: at.x,
      y: at.y,
      width: p.width,
      aspect: p.aspect,
      rotation: p.rotation,
      id: p.id,
    );
  }

  PhotoPlacement photoFromPicture(PhotoPlacement p) {
    final at = fromPicture((x: p.x, y: p.y));
    return PhotoPlacement(
      x: at.x,
      y: at.y,
      width: p.width * pictureWidth,
      aspect: p.aspect,
      rotation: p.rotation,
      id: p.id,
    );
  }

  InkStroke _mapStroke(
    InkStroke s,
    ({double x, double y}) Function(({double x, double y})) map,
    double scale,
  ) => InkStroke(
    highlighter: s.highlighter,
    color: s.color,
    size: s.size * scale,
    points: [for (final p in s.points) map(p)],
  );

  /// 이 쪽에 그릴 꾸밈 전체(쪽 좌표). 쪽 꾸밈이 있으면 그대로 쓰고, 예전 글 쪽·그림 꾸밈이
  /// 남아 있으면 같은 자리로 바꿔 함께 둔다. 예전 꾸밈의 사진은 한 장뿐이었다.
  JournalLayout decorFor(DailyRecord record) {
    final page = record.pageDecor;
    final journal = record.journal;
    final picture = record.pictureDecor;
    if (journal.isEmpty && picture.isEmpty) {
      return page ?? const JournalLayout();
    }
    final photos = (page?.photos.isNotEmpty ?? false)
        ? page!.photos
        : journal.photos.isNotEmpty
        ? [for (final p in journal.photos) photoFromSheet(p)]
        : [for (final p in picture.photos) photoFromPicture(p)];
    return JournalLayout(
      photos: photos,
      strokes: [
        for (final s in journal.strokes) _mapStroke(s, fromSheet, 1),
        for (final s in picture.strokes)
          _mapStroke(s, fromPicture, pictureWidth),
        ...?page?.strokes,
      ],
    );
  }

  /// 쪽 좌표의 사진을 글 종이 좌표로. 글이 사진 둘레를 피해 흐르는 데만 쓴다.
  List<PhotoPlacement> photosOnSheet(List<PhotoPlacement> photos) => [
    for (final p in photos)
      PhotoPlacement(
        x: p.x,
        y: p.y - textTop,
        width: p.width,
        aspect: p.aspect,
        rotation: p.rotation,
        id: p.id,
      ),
  ];

  /// 꾸밈이 내려가는 가장 아래(쪽 좌표). 글보다 아래에 그렸으면 쪽을 그만큼 늘린다.
  static double decorBottom(JournalLayout decor, {InkStroke? live}) {
    var bottom = 0.0;
    for (final s in [...decor.strokes, ?live]) {
      for (final p in s.points) {
        bottom = math.max(bottom, p.y + s.size);
      }
    }
    for (final p in decor.photos) {
      final r = math.sqrt(p.width * p.width + p.height * p.height) / 2;
      bottom = math.max(bottom, p.y + p.height / 2 + r);
    }
    return bottom;
  }
}

/// 다이어리 한 쪽: 날짜 → 그림 → 줄 노트의 글이 한 장의 종이에 이어지고, 그 위에 쪽 전체의
/// 꾸밈(사진 스티커, 형광펜, 손글씨)이 얹힌다. 날짜마다 그림은 한 장이다.
class DiaryPage extends StatelessWidget {
  const DiaryPage({
    super.key,
    required this.record,
    this.photos = const {},
    required this.showsOriginal,
    this.number,
    this.onOpenPicture,
    this.decor,
    this.liveStroke,
    this.overlay,
  });

  static const openPictureLabel = '그림 크게 보기';

  /// 넓은 화면에서도 한 줄이 너무 길어지지 않게 쪽 너비를 이만큼에서 멈춘다.
  /// 글자 크기가 쪽 너비에 맞춰 커지므로 한 줄은 늘 스무 자 남짓이다.
  static const maxWidth = 560.0;

  final DailyRecord record;

  /// 이 쪽에 붙인 사진들(이름 → 바이트, [Library.photosFor]).
  final Map<String, Uint8List> photos;
  final bool showsOriginal;
  final int? number;
  final VoidCallback? onOpenPicture;

  /// 꾸미는 중인 꾸밈(쪽 좌표). 없으면 저장된 꾸밈을 그린다.
  final JournalLayout? decor;
  final InkStroke? liveStroke;

  /// 꾸미기 화면이 쪽 전체 위에 손길·손잡이를 얹을 때 쓴다. 쪽 너비를 받는다.
  final Widget Function(double width)? overlay;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: _build(context),
      ),
    );
  }

  Widget _build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final g = PageGeometry(w);
        final shown = decor ?? g.decorFor(record);
        final title = showsOriginal ? null : record.page.title;
        final text = showsOriginal ? record.originalText : record.page.body;
        // 글은 쪽 위의 사진을 피해 흐른다. 사진 자체는 쪽 꾸밈 층에서 그린다.
        final sheetLayout = JournalLayout(
          photos: g.photosOnSheet(shown.photos),
        );
        final sheetHeight =
            JournalSheet.heightFor(
              w,
              title,
              text,
              sheetLayout,
              top: PageGeometry.sheetTop,
              minHeight: PageGeometry.sheetMinHeight,
            ) *
            w;
        final contentHeight = g.textTop * w + sheetHeight;
        final decorBottom =
            (PageGeometry.decorBottom(shown, live: liveStroke) + 0.03) * w;
        final extra = math.max(0.0, decorBottom - contentHeight);

        Widget picture = SizedBox(
          height: g.pictureBoxPx,
          child: PictureSpread(
            scene: record.page.shownScene,
            imageId: record.page.shownImageId,
            seed: record.page.seed,
            style: record.page.style,
            label: record.page.noPicture
                ? '${record.page.title} 그림 없음'
                : '${record.page.title} ${record.page.shownImageId != null ? 'AI' : record.page.style.label} 그림',
          ),
        );
        if (onOpenPicture case final open?) {
          picture = Semantics(
            button: true,
            label: openPictureLabel,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: open,
              child: MouseRegion(
                cursor: SystemMouseCursors.zoomIn,
                child: picture,
              ),
            ),
          );
        }

        return DecoratedBox(
          decoration: JournalSheet.paperDecoration,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: PageGeometry.dateBand * w,
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: JournalSheet.margin * w,
                          top: 0.045 * w,
                        ),
                        child: Text(
                          koreanDate(record.date),
                          style: JournalSheet.dateStyle(w),
                          maxLines: 1,
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: PageGeometry.side * w,
                      ),
                      child: picture,
                    ),
                    SizedBox(height: PageGeometry.gap * w),
                    JournalSheet(
                      date: koreanDate(record.date),
                      title: title,
                      text: text,
                      layout: sheetLayout,
                      number: number,
                      framed: false,
                      showDate: false,
                      top: PageGeometry.sheetTop,
                      minHeight: PageGeometry.sheetMinHeight,
                    ),
                    if (extra > 0) SizedBox(height: extra),
                  ],
                ),
                Positioned.fill(
                  child: PageDecorLayer(
                    decor: shown,
                    photos: photos,
                    liveStroke: liveStroke,
                  ),
                ),
                if (overlay case final build?) Positioned.fill(child: build(w)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 쪽 전체의 꾸밈: 사진 스티커 → 형광펜(아래 글자가 비치게 곱하기로 칠한다) → 손글씨.
/// [window] 를 주면 쪽의 그 부분(쪽 좌표)만 이 칸 크기로 보여 준다(그림 크게 보기).
class PageDecorLayer extends StatelessWidget {
  const PageDecorLayer({
    super.key,
    required this.decor,
    this.photos = const {},
    this.liveStroke,
    this.window,
  });

  final JournalLayout decor;

  /// 사진 이름 → 바이트.
  final Map<String, Uint8List> photos;
  final InkStroke? liveStroke;
  final Rect? window;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final view = window;
          final pageWidth = view == null
              ? box.maxWidth
              : box.maxWidth / view.width;
          final strokes = [...decor.strokes, ?liveStroke];
          final layer = SizedBox(
            width: pageWidth,
            height: math.max(
              box.maxHeight.isFinite ? box.maxHeight : 0,
              (PageGeometry.decorBottom(decor, live: liveStroke) + 0.1) *
                  pageWidth,
            ),
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                for (final p in decor.photos)
                  if (photos[p.id] case final bytes?)
                    PhotoSticker(placement: p, photo: bytes, width: pageWidth),
                CustomPaint(
                  painter: InkPainter(
                    strokes,
                    highlighter: true,
                    multiply: true,
                  ),
                ),
                CustomPaint(painter: InkPainter(strokes, highlighter: false)),
              ],
            ),
          );
          if (view == null) return ClipRect(child: layer);
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              maxWidth: pageWidth,
              maxHeight: double.infinity,
              child: Transform.translate(
                offset: Offset(-view.left * pageWidth, -view.top * pageWidth),
                child: layer,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 그림을 화면 가득 크게 본다. 두 손가락(또는 휠)으로 더 키우고 끌어 옮길 수 있다.
/// 그림 위에 얹은 꾸밈도 함께 보인다. 닫기 단추, 바깥 누르기, 뒤로 가기로 원래 쪽에 돌아간다.
Future<void> showPictureZoom(
  BuildContext context, {
  required DailyRecord record,
  Map<String, Uint8List> photos = const {},
}) => Navigator.push<void>(
  context,
  PageRouteBuilder(
    opaque: false,
    barrierColor: const Color(0xE6151215),
    barrierDismissible: true,
    barrierLabel: PictureZoomScreen.closeLabel,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) => PictureZoomScreen(record: record, photos: photos),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  ),
);

class PictureZoomScreen extends StatelessWidget {
  const PictureZoomScreen({
    super.key,
    required this.record,
    this.photos = const {},
  });

  static const closeLabel = '닫기';

  final DailyRecord record;
  final Map<String, Uint8List> photos;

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
                    child: LayoutBuilder(
                      builder: (context, box) {
                        // 쪽 꾸밈은 이 그림이 쪽에 놓였을 때의 좌표라, 같은 비율의 쪽으로 계산한다.
                        final pageWidth =
                            box.maxWidth / (1 - PageGeometry.side * 2);
                        final g = PageGeometry(pageWidth);
                        final decor = g.decorFor(record);
                        return PictureSpread(
                          scene: record.page.shownScene,
                          imageId: record.page.shownImageId,
                          seed: record.page.seed,
                          style: record.page.style,
                          label:
                              '${record.page.title} ${record.page.shownImageId != null ? 'AI' : record.page.style.label} 그림 크게 보기',
                          overlay: decor.isEmpty
                              ? null
                              : PageDecorLayer(
                                  decor: decor,
                                  photos: photos,
                                  window: g.pictureRect,
                                ),
                        );
                      },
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
