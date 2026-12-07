import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../models/story.dart';
import 'cross_stitch.dart';
import 'scene_composer.dart';
import 'yarn.dart';

/// 실을 몇 땀씩 묶어 미리 녹화해 둔 그림. 같은 장면은 다시 계산하지 않는다.
class YarnArtwork {
  YarnArtwork._(this.chunks);

  static final _cache = <String, YarnArtwork>{};

  static String _key(SceneSpec scene, int seed, PictureStyle style) =>
      '${style.name}#${jsonEncode(scene.toJson())}#$seed';

  /// 이미 만들어 둔 그림. 없으면 null.
  static YarnArtwork? cached(SceneSpec scene, int seed, PictureStyle style) =>
      _cache[_key(scene, seed, style)];

  /// 털실은 바로, 자수는 도안을 만드는 동안 기다렸다가 돌려준다.
  static Future<YarnArtwork> load(
    SceneSpec scene,
    int seed,
    PictureStyle style,
  ) async {
    final key = _key(scene, seed, style);
    final hit = _cache.remove(key);
    if (hit != null) return _cache[key] = hit;

    final art = switch (style) {
      PictureStyle.yarn => _record(composeScene(scene, seed), 40),
      PictureStyle.cross => _record(await composeCrossStitch(scene, seed), 4),
    };
    _cache[key] = art;
    while (_cache.length > 16) {
      _cache.remove(_cache.keys.first);
    }
    return art;
  }

  static YarnArtwork _record(List<Stitch> stitches, int perChunk) {
    final chunks = <ui.Picture>[];
    for (var i = 0; i < stitches.length; i += perChunk) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (final stitch in stitches.skip(i).take(perChunk)) {
        stitch(canvas);
      }
      chunks.add(recorder.endRecording());
    }
    return YarnArtwork._(chunks);
  }

  final List<ui.Picture> chunks;

  /// [progress] 만큼 수놓은 모습을 그린다.
  void paint(Canvas canvas, double progress) {
    final done = (chunks.length * progress).ceil();
    for (var i = 0; i < done; i++) {
      canvas.drawPicture(chunks[i]);
    }
  }
}

/// 다 수놓은 그림을 원래 크기([sceneSize], 1200×800) 그대로 PNG 로 만든다.
/// 화면과 같은 천·실·참고 사진 색을 쓰고, 책 테두리는 넣지 않는다. 기기 안에서만 그린다.
Future<Uint8List?> paintingPng(
  SceneSpec scene,
  int seed,
  PictureStyle style,
) async {
  final art =
      YarnArtwork.cached(scene, seed, style) ??
      await YarnArtwork.load(scene, seed, style);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  // 참고 사진의 색이나 고른 색 조합을 화면과 같게 입힌다.
  final tint = scene.wash;
  if (tint != null) {
    canvas.saveLayer(
      Offset.zero & sceneSize,
      Paint()
        ..colorFilter = ColorFilter.mode(
          Color(tint).withValues(alpha: 0.35),
          BlendMode.softLight,
        ),
    );
  }
  _ClothPainter(
    art,
    const AlwaysStoppedAnimation(1),
    style,
  ).paint(canvas, sceneSize);
  if (tint != null) canvas.restore();
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    sceneSize.width.toInt(),
    sceneSize.height.toInt(),
  );
  picture.dispose();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// 두 쪽에 걸친 그림. [animate] 면 빈 천에서 한 땀씩 완성된다.
class YarnPainting extends StatefulWidget {
  const YarnPainting({
    super.key,
    this.scene,
    this.seed = 0,
    this.style = PictureStyle.yarn,
    this.animate = true,
    this.onCompleted,
    this.label = '비어 있는 천',
  });

  final SceneSpec? scene;
  final int seed;
  final PictureStyle style;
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

  /// 늦게 끝난 이전 요청이 새 그림을 덮지 않게 한다.
  int _request = 0;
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
        oldWidget.style != widget.style ||
        jsonEncode(oldWidget.scene?.toJson()) !=
            jsonEncode(widget.scene?.toJson());
    if (changed) {
      _started = false;
      _needle.value = 0;
      _start();
    }
  }

  Future<void> _start() async {
    final scene = widget.scene;
    if (_started || scene == null) return;
    _started = true;
    final request = ++_request;
    final instant = !widget.animate || MediaQuery.disableAnimationsOf(context);
    _needle.duration = instant ? Duration.zero : YarnPainting.duration;

    final ready = YarnArtwork.cached(scene, widget.seed, widget.style);
    final art =
        ready ?? await YarnArtwork.load(scene, widget.seed, widget.style);
    if (!mounted || request != _request) return;
    setState(() => _art = art);
    // 화면을 그리는 도중에는 완료 알림을 보낼 수 없다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && request == _request) _needle.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _request++;
    _needle.dispose();
    super.dispose();
  }

  /// 참고 사진의 대표 색을 실 위에 은은하게 입힌다. 결과 질감은 그대로 남는다.
  Widget _tinted(Widget child) {
    final tint = widget.scene?.wash;
    if (tint == null) return child;
    return ColorFiltered(
      colorFilter: ColorFilter.mode(
        Color(tint).withValues(alpha: 0.35),
        BlendMode.softLight,
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: widget.label,
      child: AspectRatio(
        aspectRatio: sceneSize.aspectRatio,
        child: RepaintBoundary(
          child: _tinted(
            CustomPaint(
              painter: _ClothPainter(_art, _needle, widget.style),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

class _ClothPainter extends CustomPainter {
  _ClothPainter(this.art, this.progress, this.style) : super(repaint: progress);

  final YarnArtwork? art;
  final Animation<double> progress;
  final PictureStyle style;

  static final _holes = _holePoints();

  /// 십자수 천의 구멍. 한 칸마다 한 줄씩 뚫려 있다.
  static Float32List _holePoints() {
    final points = <double>[];
    for (var y = 0.0; y <= sceneSize.height; y += crossCell) {
      for (var x = 0.0; x <= sceneSize.width; x += crossCell) {
        points.addAll([x, y]);
      }
    }
    return Float32List.fromList(points);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / sceneSize.width);
    canvas.clipRect(Offset.zero & sceneSize);
    if (style == PictureStyle.cross) {
      _aida(canvas);
    } else {
      _linen(canvas);
    }
    art?.paint(canvas, progress.value);
    canvas.restore();
  }

  /// 아직 수놓지 않은 리넨 천.
  void _linen(Canvas canvas) {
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

  /// 구멍이 일정하게 뚫린 십자수 천.
  void _aida(Canvas canvas) {
    canvas.drawRect(
      Offset.zero & sceneSize,
      Paint()..color = const Color(0xFFFAF6EC),
    );
    canvas.drawRawPoints(
      ui.PointMode.points,
      _holes,
      Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.2
        ..color = const Color(0x40806A50),
    );
  }

  @override
  bool shouldRepaint(covariant _ClothPainter oldDelegate) =>
      oldDelegate.art != art || oldDelegate.style != style;
}
