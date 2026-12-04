import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import '../../services/sound_service.dart';
import '../call/call_screen.dart';
import 'garden_gate.dart';

/// 첫 화면: 안개 속의 닫힌 정원 대문. 누르면 두 문짝이 열리며 정원 안으로 들어간다.
class GateScreen extends StatefulWidget {
  const GateScreen({
    super.key,
    required this.sound,
    required this.onEntered,
    required this.onOpenBooks,
    required this.onOpenSettings,
  });

  static const gateLabel = '대문을 열고 정원으로 들어가기';
  static const booksLabel = '다이어리';
  static const settingsLabel = '설정';

  /// 문이 열리고 정원으로 들어가기까지.
  static const enterDuration = Duration(milliseconds: 1900);

  final SoundController sound;
  final VoidCallback onEntered;
  final VoidCallback onOpenBooks;
  final VoidCallback onOpenSettings;

  @override
  State<GateScreen> createState() => _GateScreenState();
}

class _GateScreenState extends State<GateScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter =
      AnimationController(vsync: this, duration: GateScreen.enterDuration)
        ..addStatusListener((status) {
          if (status.isCompleted) widget.onEntered();
        });
  bool _focused = false;
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      GardenGate.precache(context);
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  void _open() {
    if (_enter.isAnimating || _enter.isCompleted) return;
    widget.sound.playConnection();
    if (MediaQuery.disableAnimationsOf(context)) {
      _enter.value = 1;
      widget.onEntered();
    } else {
      _enter.forward();
    }
  }

  static double _span(double t, double start, double length, Curve curve) =>
      curve.transform(((t - start) / length).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _enter,
      builder: (context, _) {
        final t = _enter.value;
        final swing = _span(t, 0, 0.62, Curves.easeInOutCubic);
        final push = _span(t, 0.3, 0.7, Curves.easeInCubic);
        final through = _span(t, 0.62, 0.38, Curves.easeIn);
        return Stack(
          fit: StackFit.expand,
          children: [
            const _Haze(),
            // 문 너머로 대화창이 놓일 정원이 보인다. 들어갈수록 또렷해지고,
            // 대문을 다 지나면 이 정원 그대로 대화창이 이어진다.
            Opacity(
              opacity: _span(t, 0.1, 0.6, Curves.easeOut),
              child: ConversationBackdrop(sound: widget.sound),
            ),
            Opacity(
              opacity: 1 - through,
              child: Transform.scale(
                scale: 1 + push * 1.9,
                child: _buildGate(swing),
              ),
            ),
            if (t == 0) ..._buildChrome(),
          ],
        );
      },
    );
  }

  Widget _buildGate(double swing) {
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _open();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        label: GateScreen.gateLabel,
        onTap: _open,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _open,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: _focused
                  ? Border.all(color: const Color(0xFF9D697C), width: 2)
                  : null,
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                final width = math.min(box.maxWidth * 0.86, 380.0);
                final height = math.min(
                  width / GardenGate.design.aspectRatio,
                  box.maxHeight * 0.66,
                );
                return Center(
                  child: SizedBox(
                    width: height * GardenGate.design.aspectRatio,
                    height: height,
                    child: GardenGate(open: swing),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildChrome() => [
    Positioned(
      left: 19,
      bottom: 20,
      child: SafeArea(
        child: _RoundButton(
          label: GateScreen.booksLabel,
          icon: Icons.menu_book_outlined,
          onPressed: widget.onOpenBooks,
        ),
      ),
    ),
    // 다이어리 단추와 짝을 이루는 오른쪽 아래 설정 단추.
    Positioned(
      right: 19,
      bottom: 20,
      child: SafeArea(
        child: _RoundButton(
          label: GateScreen.settingsLabel,
          icon: Icons.settings_outlined,
          onPressed: widget.onOpenSettings,
        ),
      ),
    ),
  ];
}

/// 대문 뒤의 옅은 분홍·라일락 안개와 비껴 드는 빛.
class _Haze extends StatelessWidget {
  const _Haze();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.2, -0.35),
          radius: 1.3,
          colors: [
            Color(0xFFFBF7F7),
            Color(0xFFEFE6EE),
            Color(0xFFE3D6E2),
            Color(0xFFD8CBD6),
          ],
          stops: [0, 0.35, 0.7, 1],
        ),
      ),
      child: RepaintBoundary(child: CustomPaint(painter: _LightPainter())),
    );
  }
}

class _LightPainter extends CustomPainter {
  const _LightPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 위에서 비스듬히 내려오는 빛줄기
    for (final (x, w, a) in const [
      (0.18, 0.22, 0.32),
      (0.55, 0.14, 0.22),
      (0.8, 0.26, 0.18),
    ]) {
      final path = Path()
        ..moveTo(size.width * (x - 0.08), -10)
        ..lineTo(size.width * (x - 0.08 + w), -10)
        ..lineTo(size.width * (x + 0.25 + w), size.height)
        ..lineTo(size.width * (x + 0.25), size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFFFFFF).withValues(alpha: a),
              const Color(0x00FFFFFF),
            ],
          ).createShader(Offset.zero & size)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }
    // 종이 같은 미세한 입자
    final random = math.Random(5);
    final grain = Paint()
      ..strokeWidth = 1
      ..color = const Color(0x14806A78);
    canvas.drawPoints(PointMode.points, [
      for (var i = 0; i < size.width * size.height / 70; i++)
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
    ], grain);
  }

  @override
  bool shouldRepaint(covariant _LightPainter oldDelegate) => false;
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        child: Material(
          color: const Color(0xFFFBF8F6),
          elevation: 1,
          shadowColor: const Color(0x40000000),
          shape: const CircleBorder(side: BorderSide(color: Color(0xFFDDD3D8))),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox.square(
              dimension: 42,
              child: Icon(icon, size: 19, color: const Color(0xFF6E5C66)),
            ),
          ),
        ),
      ),
    );
  }
}
