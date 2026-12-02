import 'dart:convert';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../models/story.dart';
import 'scene_composer.dart';

/// 실을 몇 땀씩 묶어 미리 녹화해 둔 그림. 같은 장면은 다시 계산하지 않는다.
class YarnArtwork {
  YarnArtwork._(this.chunks, this.count);

  static const _chunk = 40;
  static final _cache = <String, YarnArtwork>{};

  static YarnArtwork of(SceneSpec scene, int seed) {
    final key = '${jsonEncode(scene.toJson())}#$seed';
    final hit = _cache.remove(key);
    if (hit != null) return _cache[key] = hit;
    final stitches = composeScene(scene, seed);
    final chunks = <ui.Picture>[];
    for (var i = 0; i < stitches.length; i += _chunk) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (final stitch in stitches.skip(i).take(_chunk)) {
        stitch(canvas);
      }
      chunks.add(recorder.endRecording());
    }
    final art = YarnArtwork._(chunks, stitches.length);
    _cache[key] = art;
    while (_cache.length > 16) {
      _cache.remove(_cache.keys.first);
    }
    return art;
  }

  final List<ui.Picture> chunks;
  final int count;

  /// [progress] 만큼 수놓은 모습을 그린다.
  void paint(Canvas canvas, double progress) {
    final done = (chunks.length * progress).ceil();
    for (var i = 0; i < done; i++) {
      canvas.drawPicture(chunks[i]);
    }
  }
}

/// 두 쪽에 걸친 털실 그림. [animate] 면 빈 천에서 한 땀씩 완성된다.
class YarnPainting extends StatefulWidget {
  const YarnPainting({
    super.key,
    this.scene,
    this.seed = 0,
    this.animate = true,
    this.onCompleted,
    this.label = '비어 있는 천',
  });

  final SceneSpec? scene;
  final int seed;
  final bool animate;
  final VoidCallback? onCompleted;
  final String label;

  static const duration = Duration(milliseconds: 5200);

  @override
  State<YarnPainting> createState() => _YarnPaintingState();
}

class _YarnPaintingState extends State<YarnPainting>
    with SingleTickerProviderStateMixin {
  late final AnimationController _needle = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status.isCompleted) widget.onCompleted?.call();
    });
  YarnArtwork? _art;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(YarnPainting oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.seed != widget.seed ||
        jsonEncode(oldWidget.scene?.toJson()) !=
            jsonEncode(widget.scene?.toJson());
    if (changed) {
      _started = false;
      _needle.value = 0;
      _start();
    }
  }

  void _start() {
    final scene = widget.scene;
    if (_started || scene == null) return;
    _started = true;
    _art = YarnArtwork.of(scene, widget.seed);
    final instant = !widget.animate || MediaQuery.disableAnimationsOf(context);
    _needle.duration = instant ? Duration.zero : YarnPainting.duration;
    // 화면을 그리는 도중에는 완료 알림을 보낼 수 없다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _needle.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _needle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: widget.label,
      child: AspectRatio(
        aspectRatio: sceneSize.aspectRatio,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _ClothPainter(_art, _needle),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _ClothPainter extends CustomPainter {
  _ClothPainter(this.art, this.progress) : super(repaint: progress);

  final YarnArtwork? art;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / sceneSize.width);
    canvas.clipRect(Offset.zero & sceneSize);
    _fabric(canvas);
    art?.paint(canvas, progress.value);
    canvas.restore();
  }

  /// 아직 수놓지 않은 리넨 천.
  void _fabric(Canvas canvas) {
    canvas.drawRect(
      Offset.zero & sceneSize,
      Paint()..color = const Color(0xFFF1E8D8),
    );
    final weave = Paint()
      ..strokeWidth = 1
      ..color = const Color(0x18806A50);
    for (var x = 0.0; x <= sceneSize.width; x += 6) {
      canvas.drawLine(Offset(x, 0), Offset(x, sceneSize.height), weave);
    }
    for (var v = 0.0; v <= sceneSize.height; v += 6) {
      canvas.drawLine(Offset(0, v), Offset(sceneSize.width, v), weave);
    }
  }

  @override
  bool shouldRepaint(covariant _ClothPainter oldDelegate) =>
      oldDelegate.art != art;
}
