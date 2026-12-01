import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'colors.dart';

/// 질감 에셋 경로.
abstract final class NCAssets {
  static const paperMint = 'assets/textures/paper_mint.webp';
  static const paperWarm = 'assets/textures/paper_warm.webp';

  /// 전화기 레이어. 셋 다 1260×1010 같은 캔버스라 겹치면 그대로 맞는다.
  /// 그리는 순서: cord → body → handset.
  static const phoneBody = 'assets/phone/phone_body.png';
  static const phoneHandset = 'assets/phone/phone_handset.png';
  static const phoneCord = 'assets/phone/phone_cord.png';
}

/// 종이 질감 위에 얹을 수 있는 배경 종류.
enum NCPaper {
  /// 채팅 화면 배경 (민트 종이)
  mint(NCColors.paperMint, NCAssets.paperMint, 0x2E),

  /// 봇 메시지 쪽지
  slip(NCColors.slipPaper, NCAssets.paperWarm, 0x66),

  /// 사용자 메시지 메모지
  memo(NCColors.memoPaper, NCAssets.paperWarm, 0x66),

  /// 인덱스 카드 (통화 기록)
  lilac(NCColors.lilac, NCAssets.paperWarm, 0x55),

  /// 크림색 종이 (입력창, 버튼)
  cream(NCColors.cream, NCAssets.paperWarm, 0x55);

  const NCPaper(this.color, this.texture, this.textureAlpha);

  final Color color;
  final String texture;

  /// 질감 이미지를 얼마나 진하게 섞을지 (0~255)
  final int textureAlpha;

  /// 바탕색 + 질감 이미지(곱하기). Container/DecoratedBox에 그대로 쓴다.
  BoxDecoration decoration({
    Border? border,
    BorderRadius? borderRadius,
    List<BoxShadow>? boxShadow,
  }) {
    return BoxDecoration(
      color: color,
      border: border,
      borderRadius: borderRadius,
      boxShadow: boxShadow,
      image: DecorationImage(
        image: AssetImage(texture),
        repeat: ImageRepeat.repeat,
        alignment: Alignment.topLeft,
        colorFilter: ColorFilter.mode(color.withAlpha(255 - textureAlpha), BlendMode.srcOver),
      ),
    );
  }
}

/// 화면 전체를 종이로 덮는 배경. 질감 이미지 + 아주 옅은 섬유 노이즈.
class NCPaperBackground extends StatelessWidget {
  const NCPaperBackground({super.key, this.paper = NCPaper.mint, this.grain = 0.05, required this.child});

  final NCPaper paper;

  /// 섬유 노이즈 세기 (0이면 끔)
  final double grain;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: paper.decoration(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (grain > 0) Positioned.fill(child: NCPaperGrain(intensity: grain)),
          child,
        ],
      ),
    );
  }
}

/// 절차적으로 그린 종이 섬유·먼지 노이즈. 같은 크기에서는 항상 같은 무늬가 나온다.
class NCPaperGrain extends StatelessWidget {
  const NCPaperGrain({super.key, this.intensity = 0.05, this.seed = 21});

  final double intensity;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _GrainPainter(intensity: intensity, seed: seed), size: Size.infinite),
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  _GrainPainter({required this.intensity, required this.seed});

  final double intensity;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rnd = math.Random(seed);
    final dot = Paint();
    // 점 개수 상한을 둬서 큰 화면에서도 가볍게.
    final count = math.min(6000, (size.width * size.height / 140).round());
    for (var i = 0; i < count; i++) {
      final a = (255 * intensity * (0.35 + rnd.nextDouble() * 0.65)).round().clamp(0, 255);
      dot.color = NCColors.cocoaBrown.withAlpha(a);
      canvas.drawCircle(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
        rnd.nextDouble() * 0.7 + 0.2,
        dot,
      );
    }
    // 짧은 섬유 몇 가닥
    final fiber = Paint()
      ..strokeWidth = 0.5
      ..strokeCap = StrokeCap.round;
    final fibers = math.min(160, (size.width * size.height / 4000).round());
    for (var i = 0; i < fibers; i++) {
      final p = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final ang = rnd.nextDouble() * math.pi;
      final len = 3 + rnd.nextDouble() * 9;
      fiber.color = NCColors.cocoaBrown.withAlpha((255 * intensity * 0.8).round().clamp(0, 255));
      canvas.drawLine(p, p + Offset(math.cos(ang) * len, math.sin(ang) * len), fiber);
    }
  }

  @override
  bool shouldRepaint(covariant _GrainPainter old) => old.intensity != intensity || old.seed != seed;
}

/// 십자수 원단의 미세한 격자.
class NCStitchFabric extends StatelessWidget {
  const NCStitchFabric({super.key, this.cell = 8, this.color = NCColors.cocoaBrown, this.alpha = 14});

  final double cell;
  final Color color;
  final int alpha;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(painter: _FabricPainter(cell: cell, color: color.withAlpha(alpha)), size: Size.infinite),
    );
  }
}

class _FabricPainter extends CustomPainter {
  _FabricPainter({required this.cell, required this.color});

  final double cell;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 0.6;
    for (double x = 0; x <= size.width; x += cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y <= size.height; y += cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant _FabricPainter old) => old.cell != cell || old.color != color;
}
