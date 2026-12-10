import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/foundation.dart' show setEquals;
import 'package:material_ui/material_ui.dart';

import '../../models/story.dart';
import '../../models/volume.dart';
import '../../services/library.dart';
import '../../services/sound_service.dart';
import '../../widgets/paper_page.dart';
import '../call/call_screen.dart';
import 'gate_blooms.dart';
import 'garden_gate.dart';

/// 첫 권의 시작일을 사용자에게 묻는다(오늘 이후는 고를 수 없다). 정원문과 설정이 함께 쓴다.
/// 고르지 않으면 아무것도 정하지 않는다.
Future<void> pickFirstVolumeStart(BuildContext context, Library library) async {
  final today = dateOnly(library.now());
  final records = library.records;
  final earliest = records.isEmpty ? today : dateOnly(records.first.date);
  final picked = await showDatePicker(
    context: context,
    initialDate: earliest.isAfter(today) ? today : earliest,
    firstDate: DateTime(1900),
    lastDate: today,
    helpText: GateScreen.startDateHelp,
  );
  if (picked == null) return;
  await library.startFirstVolume(picked);
}

/// 첫 화면: 안개 속의 닫힌 정원 대문. 누르면 두 문짝이 열리며 정원 안으로 들어간다.
class GateScreen extends StatefulWidget {
  const GateScreen({
    super.key,
    required this.sound,
    required this.library,
    required this.onEntered,
    required this.onOpenBooks,
    required this.onOpenSettings,
  });

  static const gateLabel = '대문을 열고 정원으로 들어가기';
  static const booksLabel = '다이어리';
  static const settingsLabel = '설정';

  /// 철문 바로 아래의 안내 문구. 글자일 뿐 누르는 곳이 아니다(대문을 누르면 열린다).
  static const inviteLabel = '터치로 열어주세요';

  /// 첫 권의 시작일을 아직 고르지 않았을 때. 임의로 정하지 않고 사용자에게 묻는다.
  static const startDateLabel = '다이어리 시작일 정하기';
  static const startDateHelp = '첫 다이어리를 시작한 날';

  /// 지금 권이 완성되었을 때.
  static const nextVolumeLabel = '새 다이어리 시작';

  static String nextVolumeQuestion(DiaryVolume done, VolumePeriod next) =>
      '${done.number}권이 완성됐어요. ${done.number}권을 보관하고 오늘 시작하는 '
      '${done.number + 1}권으로 넘어갈까요? 정원문은 장식 없는 철문으로 돌아가요. '
      '새 권의 완성 기준은 ${next.label}이에요.';

  /// 새로 기록한 날의 장식이 자라는 시간.
  static const growDuration = Duration(milliseconds: 1400);

  /// 문이 열리고 정원으로 들어가기까지.
  static const enterDuration = Duration(milliseconds: 1900);

  final SoundController sound;

  /// 다이어리 권과 기록. 기록한 날만큼 정원문에 장식이 자란다.
  final Library library;
  final VoidCallback onEntered;
  final VoidCallback onOpenBooks;
  final VoidCallback onOpenSettings;

  @override
  State<GateScreen> createState() => _GateScreenState();
}

class _GateScreenState extends State<GateScreen> with TickerProviderStateMixin {
  late final AnimationController _enter =
      AnimationController(vsync: this, duration: GateScreen.enterDuration)
        ..addStatusListener((status) {
          if (status.isCompleted) widget.onEntered();
        });
  late final AnimationController _grow = AnimationController(
    vsync: this,
    duration: GateScreen.growDuration,
  );
  bool _focused = false;
  bool _precached = false;

  /// 이번에 처음 자라는 장식의 날짜.
  Set<String> _fresh = {};

  @override
  void initState() {
    super.initState();
    widget.library.addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  /// 기록이 바뀌면 장식을 맞춘다. 새 날짜는 자라는 모습으로, 지운 날짜는 바로 사라진다.
  void _sync() {
    if (!mounted) return;
    final library = widget.library;
    if (library.volume == null) return;
    final dates = library.decoratedDates();
    final shown = library.gateShown;
    final fresh = dates.difference(shown);
    if (fresh.isEmpty || MediaQuery.disableAnimationsOf(context)) {
      if (!setEquals(dates, shown)) library.setGateShown(dates);
      if (_fresh.isNotEmpty) setState(() => _fresh = {});
      return;
    }
    if (_grow.isAnimating && setEquals(fresh, _fresh)) return;
    setState(() => _fresh = fresh);
    _grow.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      library.setGateShown(library.decoratedDates());
      setState(() => _fresh = {});
    });
  }

  GateBlooms? _blooms() {
    final volume = widget.library.volume;
    if (volume == null) return null;
    final dates = widget.library.decoratedDates(volume);
    final grown = <int>{};
    final fresh = <int>{};
    for (final record in widget.library.records) {
      final key = dateKey(record.date);
      if (!dates.contains(key)) continue;
      final day = volume.dayIndex(record.date);
      grown.add(day);
      if (_fresh.contains(key)) fresh.add(day);
    }
    return GateBlooms(
      volume: volume,
      grown: grown,
      fresh: fresh,
      growth: _grow.value,
    );
  }

  Future<void> _pickStart() => pickFirstVolumeStart(context, widget.library);

  Future<void> _startNext() async {
    final done = widget.library.volume;
    if (done == null) return;
    final ok = await confirmAction(
      context,
      message: GateScreen.nextVolumeQuestion(done, widget.library.nextPeriod),
      action: GateScreen.nextVolumeLabel,
    );
    if (!ok || !mounted) return;
    await widget.library.startNextVolume();
  }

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
    widget.library.removeListener(_sync);
    _grow.dispose();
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
      animation: Listenable.merge([_enter, _grow, widget.library]),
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
                final height = _gateHeight(box.biggest);
                return Center(
                  child: SizedBox(
                    width: height * GardenGate.design.aspectRatio,
                    height: height,
                    child: GardenGate(open: swing, blooms: _blooms()),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// 화면 크기에 맞춘 철문의 높이. 안내 문구를 철문 바로 아래에 두는 데도 쓴다.
  /// 철문 아래에 안내 문구와 아래 단추들이 들어갈 자리를 남긴다.
  static double _gateHeight(Size box) {
    final width = math.min(box.width * 0.86, 380.0);
    return math.max(
      math.min(
        math.min(width / GardenGate.design.aspectRatio, box.height * 0.66),
        box.height - 300,
      ),
      box.height * 0.4,
    );
  }

  List<Widget> _buildChrome() => [
    // 철문 바로 아래의 안내 문구(2026-12-04 사용자 요청). 단추처럼 보이거나 눌리지 않는다.
    // 글자 위를 눌러도 대문이 열리지 않게 손길을 여기서 멈춘다.
    Positioned.fill(
      child: LayoutBuilder(
        builder: (context, box) {
          final gateHeight = _gateHeight(box.biggest);
          final top = math.min(
            box.maxHeight / 2 + gateHeight / 2 + 14,
            box.maxHeight - 132,
          );
          return Stack(
            children: [
              Positioned(
                left: 24,
                right: 24,
                top: top,
                child: AbsorbPointer(
                  child: Text(
                    GateScreen.inviteLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      height: 1.35,
                      color: const Color(0xFF4E3C47),
                      shadows: [
                        for (final blur in const [3.0, 10.0])
                          Shadow(
                            color: const Color(0xE6FFFBF8),
                            blurRadius: blur,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
    Positioned(
      left: 16,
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
      right: 16,
      bottom: 20,
      child: SafeArea(
        child: _RoundButton(
          label: GateScreen.settingsLabel,
          icon: Icons.settings_outlined,
          onPressed: widget.onOpenSettings,
        ),
      ),
    ),
    if (widget.library.volume == null)
      _volumeButton(GateScreen.startDateLabel, Icons.event_outlined, _pickStart)
    else if (widget.library.volumeComplete)
      _volumeButton(
        GateScreen.nextVolumeLabel,
        Icons.auto_stories_outlined,
        _startNext,
      ),
  ];

  /// 두 둥근 단추 사이 가운데 아래. 대문을 가리지 않고 누르지 않아도 된다.
  /// 좌우 80은 둥근 단추(가장자리 16 + 지름 56) 끝에서 8 더 띄운 곳이라 좁은 화면에서도 서로 닿지 않는다.
  Widget _volumeButton(String label, IconData icon, VoidCallback onPressed) =>
      Positioned(
        left: 80,
        right: 80,
        bottom: 22,
        child: SafeArea(
          child: Center(
            child: FilledButton.tonalIcon(
              onPressed: onPressed,
              icon: Icon(icon, size: 18),
              label: Text(label),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFBF8F6),
                foregroundColor: const Color(0xFF6E5C66),
                minimumSize: const Size(0, 40),
                side: const BorderSide(color: Color(0xFFDDD3D8)),
                elevation: 1,
              ),
            ),
          ),
        ),
      );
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

  /// 오프닝 아래 다이어리·설정 단추의 지름(터치 영역).
  static const size = 56.0;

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
            // 2026-12-10 사용자 요청으로 42 → 56. 아이콘도 함께 키운다.
            child: SizedBox.square(
              dimension: _RoundButton.size,
              child: Icon(icon, size: 26, color: const Color(0xFF6E5C66)),
            ),
          ),
        ),
      ),
    );
  }
}
