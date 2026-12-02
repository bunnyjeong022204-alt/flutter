import 'package:material_ui/material_ui.dart';

/// 입력창 옆의 마이크. 누르면 음성 입력 상태가 되고, 다시 누르면 글쓰기로 돌아온다.
/// 둥근 옛날 리본 마이크 모양이고, 초록 날개의 전송 단추와 겹치지 않게 미색 바탕이다.
class MicButton extends StatelessWidget {
  const MicButton({
    super.key,
    required this.listening,
    required this.onPressed,
  });

  static const startLabel = '음성 입력 시작';
  static const stopLabel = '음성 입력 끝내기';

  final bool listening;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final label = listening ? stopLabel : startLabel;
    final enabled = onPressed != null;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        toggled: listening,
        enabled: enabled,
        label: label,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: Material(
            color: listening
                ? const Color(0xFFF6E4EC)
                : const Color(0xFFFBF7EE),
            shape: CircleBorder(
              side: BorderSide(
                color: listening
                    ? const Color(0xFF9E6274)
                    : const Color(0xFFCFC3B3),
                width: listening ? 1.6 : 1,
              ),
            ),
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: SizedBox.square(
                dimension: 44,
                child: Center(
                  child: CustomPaint(
                    size: const Size(20, 26),
                    painter: _MicPainter(
                      color: listening
                          ? const Color(0xFF7B273D)
                          : const Color(0xFF5B4F4A),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MicPainter extends CustomPainter {
  const _MicPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 20, size.height / 26);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..color = color;
    // 캡슐 모양 머리와 가로 그릴
    final head = RRect.fromLTRBR(5, 1, 15, 15, const Radius.circular(5));
    canvas.drawRRect(head, line);
    for (final y in const [5.0, 8.0, 11.0]) {
      canvas.drawLine(Offset(7.5, y), Offset(12.5, y), line..strokeWidth = 1.1);
    }
    line.strokeWidth = 1.7;
    // 받침 고리와 기둥, 받침대
    canvas.drawArc(const Rect.fromLTRB(2, 6, 18, 20), 0.15, 2.84, false, line);
    canvas.drawLine(const Offset(10, 20), const Offset(10, 24), line);
    canvas.drawLine(const Offset(6, 24.5), const Offset(14, 24.5), line);
  }

  @override
  bool shouldRepaint(covariant _MicPainter oldDelegate) =>
      oldDelegate.color != color;
}
