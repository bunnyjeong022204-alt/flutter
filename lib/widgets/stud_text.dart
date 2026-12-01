import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app/theme/theme.dart';

/// 글자를 은색 스터드(큐빅 구슬) 점으로 찍는다. 로고나 확정 순간에만 쓴다.
///
/// 글자를 한 번 그려서 픽셀을 샘플링하고, 점 위치를 캐시해 둔다.
class NCStudText extends StatefulWidget {
  const NCStudText(
    this.text, {
    super.key,
    this.fontSize = 40,
    this.fontFamily = NCFonts.ui,
    this.fontWeight = FontWeight.w700,
    this.spacing = 4.2,
    this.beadRadius = 1.75,
  });

  final String text;
  final double fontSize;
  final String fontFamily;
  final FontWeight fontWeight;

  /// 점 사이 간격(논리 픽셀)
  final double spacing;
  final double beadRadius;

  @override
  State<NCStudText> createState() => _NCStudTextState();
}

class _NCStudTextState extends State<NCStudText> {
  List<Offset> _dots = const [];
  Size _size = Size.zero;
  int _job = 0;

  @override
  void initState() {
    super.initState();
    _sample();
  }

  @override
  void didUpdateWidget(covariant NCStudText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text ||
        old.fontSize != widget.fontSize ||
        old.fontFamily != widget.fontFamily ||
        old.fontWeight != widget.fontWeight ||
        old.spacing != widget.spacing) {
      _sample();
    }
  }

  Future<void> _sample() async {
    final job = ++_job;
    final tp = TextPainter(
      text: TextSpan(
        text: widget.text,
        style: TextStyle(
          fontFamily: widget.fontFamily,
          fontSize: widget.fontSize,
          fontWeight: widget.fontWeight,
          color: const Color(0xFF000000),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = tp.width.ceil().clamp(1, 4000), h = tp.height.ceil().clamp(1, 1000);
    final rec = ui.PictureRecorder();
    tp.paint(Canvas(rec), Offset.zero);
    final img = await rec.endRecording().toImage(w, h);
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    img.dispose();
    if (data == null || !mounted || job != _job) return;
    final bytes = data.buffer.asUint8List();
    final dots = <Offset>[];
    final step = widget.spacing;
    for (double y = step / 2; y < h; y += step) {
      // 줄마다 반 칸씩 엇갈려 큐빅이 촘촘해 보이게
      final shift = ((y / step).floor().isOdd) ? step / 2 : 0.0;
      for (double x = step / 2 + shift; x < w; x += step) {
        final i = (y.floor() * w + x.floor()) * 4 + 3;
        if (i < bytes.length && bytes[i] > 110) dots.add(Offset(x, y));
      }
    }
    setState(() {
      _dots = dots;
      _size = Size(w.toDouble(), h.toDouble());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.text,
      child: CustomPaint(size: _size, painter: _StudPainter(_dots, widget.beadRadius)),
    );
  }
}

class _StudPainter extends CustomPainter {
  _StudPainter(this.dots, this.r);

  final List<Offset> dots;
  final double r;

  @override
  void paint(Canvas canvas, Size size) {
    final shadow = Paint()..color = const Color(0x8025202A);
    final glint = Paint()..color = const Color(0xE6FFFFFF);
    for (final d in dots) {
      canvas.drawCircle(d + Offset(0, r * .45), r * 1.02, shadow);
      final bead = Paint()
        ..shader = ui.Gradient.radial(
          d + Offset(-r * .4, -r * .5),
          r * 1.6,
          const [Color(0xFFFFFFFF), Color(0xFFF5F2E7), Color(0xFFA9A9A3), Color(0xFF535356), Color(0xFFE4E4DD)],
          const [0, .13, .48, .82, 1],
        );
      canvas.drawCircle(d, r, bead);
      canvas.drawCircle(d + Offset(-r * .35, -r * .4), r * .28, glint);
    }
  }

  @override
  bool shouldRepaint(covariant _StudPainter old) => old.dots != dots || old.r != r;
}
