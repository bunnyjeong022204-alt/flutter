import 'package:material_ui/material_ui.dart';

import '../services/sound_service.dart';

/// 효과음 켜기/끄기 단추.
class SoundToggle extends StatelessWidget {
  const SoundToggle({super.key, required this.sound, this.compact = false});

  static const onLabel = '효과음 켜기';
  static const offLabel = '효과음 끄기';

  final SoundController sound;

  /// 채팅 상단에서는 조금 작게 그린다.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sound,
      builder: (context, _) {
        final on = sound.enabled;
        final label = on ? offLabel : onLabel;
        final ink = on ? const Color(0xFF7B273D) : const Color(0xFF574E49);
        final fill = on
            ? const Color(0xFFF6E4EC)
            : compact
            ? const Color(0xFFF7F4ED)
            : const Color(0xFFFFFFFF);
        final edge = on
            ? const Color(0xFFD9A5BA)
            : compact
            ? const Color(0xFFB9C6C0)
            : const Color(0xFFDDD9D4);

        return Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: Semantics(
            button: true,
            toggled: on,
            label: label,
            child: Material(
              color: fill,
              elevation: compact ? 0 : 1,
              shadowColor: const Color(0x40000000),
              shape: CircleBorder(side: BorderSide(color: edge)),
              child: InkWell(
                onTap: sound.toggle,
                customBorder: const CircleBorder(),
                child: SizedBox.square(
                  dimension: compact ? 36 : 42,
                  child: Center(
                    child: CustomPaint(
                      size: Size.square(compact ? 17 : 19),
                      painter: _SpeakerPainter(on: on, color: ink),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SpeakerPainter extends CustomPainter {
  const _SpeakerPainter({required this.on, required this.color});

  final bool on;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    final path = Path()
      ..moveTo(11, 5)
      ..lineTo(6, 9)
      ..lineTo(3, 9)
      ..lineTo(3, 15)
      ..lineTo(6, 15)
      ..lineTo(11, 19)
      ..close();
    if (on) {
      path
        ..moveTo(15, 9)
        ..arcToPoint(const Offset(15, 15), radius: const Radius.circular(5))
        ..moveTo(18, 6)
        ..arcToPoint(const Offset(18, 18), radius: const Radius.circular(9));
    } else {
      path
        ..moveTo(17, 9)
        ..lineTo(22, 15)
        ..moveTo(22, 9)
        ..lineTo(17, 15);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SpeakerPainter oldDelegate) =>
      oldDelegate.on != on || oldDelegate.color != color;
}
