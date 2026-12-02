import 'package:material_ui/material_ui.dart';

/// 로터리 다이얼의 손가락 멈춤쇠를 닮은 전송 버튼.
class DialSendButton extends StatelessWidget {
  const DialSendButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Tooltip(
      message: '메시지 전송',
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: '메시지 전송',
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: const CustomPaint(
              size: Size.square(46),
              painter: _DialPainter(),
            ),
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 2;
    final bounds = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center + const Offset(0, 2),
      radius,
      Paint()
        ..color = const Color(0x44000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.36, -0.5),
          radius: 0.95,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFD3D2CB),
            Color(0xFF777976),
            Color(0xFF242626),
          ],
          stops: [0, 0.18, 0.45, 0.95],
        ).createShader(bounds),
    );
    canvas.drawCircle(center, 5.5, Paint()..color = const Color(0xFF242525));

    // 손가락 멈춤쇠
    canvas.save();
    canvas.translate(size.width - 8, 16);
    canvas.rotate(0.35);
    final stop = Rect.fromCenter(
      center: const Offset(0, -7),
      width: 4.5,
      height: 17,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(stop, const Radius.circular(3)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF666666), Color(0xFFFFFFFF), Color(0xFF777777)],
        ).createShader(stop),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DialPainter oldDelegate) => false;
}
