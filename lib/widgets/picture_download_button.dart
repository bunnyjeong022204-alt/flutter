import 'package:material_ui/material_ui.dart';

import '../features/stitch/stitch_animation.dart';
import '../models/story.dart';
import '../services/file_download.dart';
import 'paper_page.dart';

/// 지금 보이는 그림을 PNG 로 이 기기에 내려받는다. 기기 안에서 그리고, 서버로 보내지 않는다.
class PictureDownloadButton extends StatefulWidget {
  const PictureDownloadButton({
    super.key,
    required this.scene,
    required this.seed,
    required this.style,
    required this.date,
  });

  static const label = '그림 다운로드';
  static const noPictureNotice = '아직 내려받을 그림이 없어요. 그림이 만들어진 뒤 다시 눌러 주세요.';
  static const failedNotice = '그림을 내려받지 못했어요. 잠시 뒤 다시 해 주세요.';
  static const startedNotice = '그림 파일을 내려받기 시작했어요.';

  /// 없으면 아직 그림이 없다.
  final SceneSpec? scene;
  final int seed;
  final PictureStyle style;

  /// 파일 이름에 들어갈 기록의 날짜.
  final DateTime date;

  /// `일필로_그림_2026-12-04.png`
  static String fileName(DateTime date) => '일필로_그림_${dateKey(date)}.png';

  @override
  State<PictureDownloadButton> createState() => _PictureDownloadButtonState();
}

class _PictureDownloadButtonState extends State<PictureDownloadButton> {
  bool _busy = false;

  Future<void> _download() async {
    final scene = widget.scene;
    if (scene == null) {
      showNotice(context, PictureDownloadButton.noPictureNotice);
      return;
    }
    setState(() => _busy = true);
    var ok = false;
    try {
      final png = await paintingPng(scene, widget.seed, widget.style);
      if (png != null) {
        ok = await FileDownload.save(
          png,
          PictureDownloadButton.fileName(widget.date),
          'image/png',
        );
      }
    } catch (e) {
      debugPrint('그림 파일을 만들지 못했어요: $e');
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
    return TextButton.icon(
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
