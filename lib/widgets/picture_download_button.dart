import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/colors.dart';
import '../app/theme/typography.dart';
import '../features/books/diary_page.dart';
import '../features/stitch/stitch_animation.dart';
import '../models/story.dart';
import '../services/file_download.dart';
import '../services/page_pictures.dart';
import 'action_pill.dart';
import 'paper_page.dart';

/// 다이어리 한 쪽 전체(날짜·그림·꾸밈·글)를 한 장의 PNG 로 이 기기에 내려받는다
/// (2026-12-07 사용자 요청). 기기 안에서 그리고, 서버로 보내지 않는다.
class PictureDownloadButton extends StatefulWidget {
  const PictureDownloadButton({
    super.key,
    required this.record,
    this.photos = const {},
    this.showsOriginal = false,
    this.number,
    this.compact = false,
  });

  static const label = '그림 다운로드';
  static const noPictureNotice = '아직 내려받을 그림이 없어요. 그림이 만들어진 뒤 다시 눌러 주세요.';
  static const failedNotice = '그림을 내려받지 못했어요. 잠시 뒤 다시 해 주세요.';
  static const startedNotice = '페이지 그림 파일을 내려받기 시작했어요.';

  /// 내려받는 쪽의 너비(논리 픽셀)와 배율. 파일은 가로 [exportWidth] × [exportScale] 픽셀이다.
  static const exportWidth = 540.0;
  static const exportScale = 2.0;

  /// 쪽 둘레의 여백(논리 픽셀).
  static const exportMargin = 16.0;

  /// 내려받을 쪽. 없으면 아직 그림이 없다. 누를 때 부르므로 지금 고친 글이 들어간다.
  final DailyRecord? Function() record;

  /// 쪽에 붙인 사진 스티커(이름 → 바이트).
  final Map<String, Uint8List> photos;
  final bool showsOriginal;
  final int? number;

  /// 글자 없이 다운로드 아이콘 하나로 보인다(오늘의 페이지, 2026-12-11 사용자 요청).
  final bool compact;

  /// `일필로_페이지_2026-12-04.png`
  static String fileName(DateTime date) => '일필로_페이지_${dateKey(date)}.png';

  @override
  State<PictureDownloadButton> createState() => _PictureDownloadButtonState();
}

class _PictureDownloadButtonState extends State<PictureDownloadButton> {
  bool _busy = false;

  Future<void> _download() async {
    final record = widget.record();
    if (record == null) {
      showNotice(context, PictureDownloadButton.noPictureNotice);
      return;
    }
    setState(() => _busy = true);
    var ok = false;
    try {
      final png = await pagePng(
        context,
        record: record,
        photos: widget.photos,
        showsOriginal: widget.showsOriginal,
        number: widget.number,
      );
      if (png != null) {
        ok = await FileDownload.save(
          png,
          PictureDownloadButton.fileName(record.date),
          'image/png',
        );
      }
    } catch (e) {
      debugPrint('페이지 그림 파일을 만들지 못했어요: $e');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    showNotice(
      context,
      ok
          ? PictureDownloadButton.startedNotice
          : PictureDownloadButton.failedNotice,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return IconButton(
        tooltip: PictureDownloadButton.label,
        onPressed: _busy ? null : _download,
        icon: _busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.download_rounded, size: 20),
      );
    }
    return ActionPill(
      onPressed: _busy ? null : _download,
      icon: _busy
          ? const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.download_rounded, size: 18),
      label: const Text(PictureDownloadButton.label),
    );
  }
}

/// 다이어리와 같은 [DiaryPage] 를 화면 밖에 한 번 그려 PNG 로 굽는다.
/// 화면에 보이는 쪽과 같은 배치라 꾸밈(사진 스티커·형광펜·손글씨)도 같은 자리에 들어간다.
Future<Uint8List?> pagePng(
  BuildContext context, {
  required DailyRecord record,
  Map<String, Uint8List> photos = const {},
  bool showsOriginal = false,
  int? number,
}) async {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return null;
  // 그림과 사진을 먼저 준비해 두면 쪽이 처음 그려질 때 이미 다 들어 있다.
  final page = record.page;
  if (!page.noPicture) {
    await YarnArtwork.load(page.scene, page.seed, page.style);
  }
  for (final photo in photos.values) {
    if (!context.mounted) break;
    await precacheImage(MemoryImage(photo), context);
  }
  // AI 그림도 먼저 준비해 둔다.
  if (PagePictures.of(page.shownImageId) case final image?
      when context.mounted) {
    await precacheImage(MemoryImage(image), context);
  }
  if (!context.mounted) return null;

  const width = PictureDownloadButton.exportWidth;
  const margin = PictureDownloadButton.exportMargin;
  final key = GlobalKey();
  final entry = OverlayEntry(
    builder: (context) => Positioned(
      // 화면 밖(왼쪽)에 둔다. 사용자에게는 보이지 않는다.
      left: -(width + margin * 2) * 3,
      top: 0,
      width: width + margin * 2,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: MediaQuery(
            // 수놓는 움직임 없이 다 된 그림으로 그린다.
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.noScaling,
            ),
            child: A2zScope(
              child: Material(
                type: MaterialType.transparency,
                child: RepaintBoundary(
                  key: key,
                  child: ColoredBox(
                    color: NCColors.cream,
                    child: Padding(
                      padding: const EdgeInsets.all(margin),
                      child: DiaryPage(
                        record: record,
                        photos: photos,
                        showsOriginal: showsOriginal,
                        number: number,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  try {
    // 그림이 들어오고(한 프레임) 바늘이 끝까지 가는(한 프레임) 동안 기다린다.
    for (var i = 0; i < 4; i++) {
      await WidgetsBinding.instance.endOfFrame;
    }
    final boundary = key.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    final image = await boundary.toImage(
      pixelRatio: PictureDownloadButton.exportScale,
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    entry.remove();
  }
}
