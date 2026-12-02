import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import 'colors.dart';

abstract final class NCTextures {
  static const mintAsset = 'assets/textures/paper_mint.webp';
  static const warmAsset = 'assets/textures/paper_warm.webp';

  /// 색지 위에 종이 사진을 반복해서 겹친다.
  static BoxDecoration paper({
    required Color color,
    String asset = warmAsset,
    double opacity = 0.45,
    BorderRadiusGeometry? borderRadius,
    BoxBorder? border,
    List<BoxShadow>? boxShadow,
  }) {
    return BoxDecoration(
      color: color,
      image: DecorationImage(
        image: AssetImage(asset),
        repeat: ImageRepeat.repeat,
        alignment: Alignment.topLeft,
        fit: BoxFit.none,
        opacity: opacity,
      ),
      borderRadius: borderRadius,
      border: border,
      boxShadow: boxShadow,
    );
  }
}

/// 채팅 화면 바탕: 민트색 종이 + 미세한 입자와 섬유.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: NCTextures.paper(
        color: NCColors.paperMint,
        asset: NCTextures.mintAsset,
        opacity: 0.35,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _GrainPainter()),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  const _GrainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 씨앗값을 고정해서 다시 그려도 무늬가 흔들리지 않게 한다.
    final random = math.Random(7);
    Offset next() => Offset(
      random.nextDouble() * size.width,
      random.nextDouble() * size.height,
    );

    final grains = (size.width * size.height / 90).round();
    canvas.drawPoints(
      PointMode.points,
      List.generate(grains, (_) => next()),
      Paint()
        ..strokeWidth = 1
        ..color = const Color(0x1A4A463E),
    );

    final fiber = Paint()
      ..strokeWidth = 0.6
      ..color = const Color(0x1F6B6258);
    for (var i = 0; i < grains ~/ 40; i++) {
      final start = next();
      final angle = random.nextDouble() * math.pi;
      final length = 2 + random.nextDouble() * 5;
      canvas.drawLine(
        start,
        start + Offset(math.cos(angle), math.sin(angle)) * length,
        fiber,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrainPainter oldDelegate) => false;
}
