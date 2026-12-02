import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import 'call_header.dart';

/// 전화를 받은 직후의 화면: 음성 표시, 통화 중, 끊기만 있다.
/// 잠시 뒤 채팅으로 넘어가는 단추가 나타난다. (실제 음성 대화는 아직 없다)
class VoicePhase extends StatelessWidget {
  const VoicePhase({
    super.key,
    required this.elapsed,
    required this.offerChat,
    required this.onChat,
    required this.onHangUp,
  });

  static const chatLabel = '채팅으로 할래요';
  static const voiceLabel = '음성 통화 중';

  /// 받은 뒤 채팅 단추가 나오기까지.
  static const offerDelay = Duration(seconds: 2);

  final Duration Function() elapsed;
  final bool offerChat;
  final VoidCallback onChat;
  final VoidCallback onHangUp;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const Spacer(flex: 3),
          const _Earpiece(),
          const SizedBox(height: 34),
          const Text(
            '통화 중',
            style: TextStyle(fontSize: 18, color: Color(0xFFF4F0E8)),
          ),
          const SizedBox(height: 6),
          _Ticking(
            builder: (_) => Text(
              CallHeader.format(elapsed()),
              style: const TextStyle(
                fontSize: 15,
                letterSpacing: 1,
                fontFeatures: [FontFeature.tabularFigures()],
                color: Color(0xCCF4F0E8),
              ),
            ),
          ),
          const Spacer(flex: 4),
          AnimatedOpacity(
            opacity: offerChat ? 1 : 0,
            duration: const Duration(milliseconds: 600),
            child: AnimatedSlide(
              offset: offerChat ? Offset.zero : const Offset(0, 0.4),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              child: IgnorePointer(
                ignoring: !offerChat,
                child: ExcludeSemantics(
                  excluding: !offerChat,
                  child: OutlinedButton(
                    onPressed: onChat,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: NCColors.inkBlack,
                      backgroundColor: const Color(0xEEF4EEE2),
                      side: const BorderSide(color: Color(0xFFD9D0C2)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    child: const Text(
                      chatLabel,
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: onHangUp,
            style: FilledButton.styleFrom(
              backgroundColor: NCColors.cherryBurgundy,
              minimumSize: const Size(120, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            child: const Text(
              '끊기',
              style: TextStyle(fontSize: 16, color: NCColors.pureWhite),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

/// 매초 다시 그린다.
class _Ticking extends StatefulWidget {
  const _Ticking({required this.builder});

  final WidgetBuilder builder;

  @override
  State<_Ticking> createState() => _TickingState();
}

class _TickingState extends State<_Ticking> {
  late final Timer _timer = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

/// 수화기의 송화구처럼 구멍 뚫린 금속 원판. 둘레로 소리가 번진다.
class _Earpiece extends StatefulWidget {
  const _Earpiece();

  @override
  State<_Earpiece> createState() => _EarpieceState();
}

class _EarpieceState extends State<_Earpiece>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && !_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: VoicePhase.voiceLabel,
      child: SizedBox.square(
        dimension: 220,
        child: CustomPaint(painter: _EarpiecePainter(_wave)),
      ),
    );
  }
}

class _EarpiecePainter extends CustomPainter {
  _EarpiecePainter(this.wave) : super(repaint: wave);

  final Animation<double> wave;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const radius = 54.0;
    // 번지는 점선 고리
    for (final delay in const [0.0, 0.5]) {
      final t = (wave.value + delay) % 1;
      final r = radius + 8 + t * 50;
      final dots = (r * 0.9).round();
      final paint = Paint()
        ..color = const Color(0xFFF4F0E8).withValues(alpha: (1 - t) * 0.55)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.2;
      canvas.drawPoints(PointMode.points, [
        for (var i = 0; i < dots; i++)
          center +
              Offset(
                    math.cos(i / dots * math.pi * 2),
                    math.sin(i / dots * math.pi * 2),
                  ) *
                  r,
      ], paint);
    }
    final disc = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center + const Offset(0, 6),
      radius,
      Paint()
        ..color = const Color(0x55201828)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.45),
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFD8D7D0),
            Color(0xFF8C8D8A),
            Color(0xFF3E3F40),
          ],
          stops: [0, 0.22, 0.65, 1],
        ).createShader(disc),
    );
    canvas.drawCircle(
      center,
      radius - 9,
      Paint()..color = const Color(0xFF2B2A2B),
    );
    canvas.drawCircle(
      center,
      radius - 11,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFF5B5A58), Color(0xFF1E1D1E)],
        ).createShader(disc),
    );
    // 송화구 구멍
    final hole = Paint()..color = const Color(0xFF0E0D0E);
    final rim = Paint()..color = const Color(0x55FFFFFF);
    canvas.drawCircle(center, 3.4, hole);
    for (final (ring, count) in const [(12.0, 6), (22.0, 12), (32.0, 18)]) {
      for (var i = 0; i < count; i++) {
        final p =
            center +
            Offset(
                  math.cos(i / count * math.pi * 2),
                  math.sin(i / count * math.pi * 2),
                ) *
                ring;
        canvas.drawCircle(p + const Offset(0.6, 0.8), 3.2, rim);
        canvas.drawCircle(p, 3.2, hole);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EarpiecePainter oldDelegate) => false;
}
