import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme/theme.dart';

/// 버건디 클립 색의 주요 버튼 (예: 끊기)
class NCPrimaryButton extends StatelessWidget {
  const NCPrimaryButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: NCColors.cherryBurgundy,
            borderRadius: BorderRadius.circular(NCRadius.button),
            boxShadow: const [BoxShadow(color: Color(0x20431320), offset: Offset(0, 3), blurRadius: 5)],
          ),
          child: Text(label, style: NCTypography.button),
        ),
      ),
    );
  }
}

/// 둥근 아이콘 버튼 (스피커 토글 등). 켜지면 로즈 색으로 바뀐다.
class NCRoundToggle extends StatelessWidget {
  const NCRoundToggle({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.active = false,
    this.onPressed,
    this.size = 42,
  });

  final IconData icon;
  final String semanticLabel;
  final bool active;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: active,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onPressed,
        child: AnimatedContainer(
          duration: NCMotion.sticker,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? NCColors.rosePinkLight : NCColors.pureWhite,
            border: Border.all(color: active ? const Color(0xFFD9A5BA) : const Color(0xFFDDD9D4)),
            boxShadow: NCShadows.button,
          ),
          child: Icon(icon, size: size * .45, color: active ? const Color(0xFF7B273D) : const Color(0xFF574E49)),
        ),
      ),
    );
  }
}

/// 로터리 다이얼의 손가락 멈춤쇠를 닮은 전송 버튼 (크롬 원판 + 가운데 구멍 + 멈춤쇠).
class NCDialSendButton extends StatelessWidget {
  const NCDialSendButton({super.key, this.onPressed, this.size = 42});

  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: '메시지 전송',
      child: GestureDetector(
        onTap: onPressed,
        child: Opacity(
          opacity: enabled ? 1 : .55,
          child: CustomPaint(size: Size.square(size), painter: _DialStopPainter()),
        ),
      ),
    );
  }
}

class _DialStopPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(c + const Offset(0, 2), r, Paint()..color = const Color(0x44000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.36, -.5),
          colors: const [Color(0xFFFFFFFF), Color(0xFFD3D2CB), Color(0xFF777976), Color(0xFF242626)],
          stops: const [0, .15, .35, .73],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(c, r, Paint()..style = PaintingStyle.stroke..color = const Color(0xFF5B5960));
    canvas.drawCircle(c, r * .24, Paint()..color = const Color(0xFF242525));
    // 멈춤쇠
    canvas.save();
    canvas.translate(c.dx + r * .62, c.dy - r * .2);
    canvas.rotate(20 * math.pi / 180);
    final stop = RRect.fromRectAndRadius(Rect.fromLTWH(-r * .1, -r * .75, r * .2, r * .72), Radius.circular(r * .1));
    canvas.drawRRect(
      stop,
      Paint()
        ..shader = const LinearGradient(colors: [Color(0xFF666666), Color(0xFFFFFFFF), Color(0xFF777777)])
            .createShader(stop.outerRect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
