import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, PointMode;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import '../../app/theme/colors.dart';
import '../../services/sound_service.dart';
import '../../widgets/sound_toggle.dart';
import 'phone_receiver_animation.dart';

/// 첫 화면. 설명이나 로고 없이 전화기만 보인다.
class IntroScreen extends StatefulWidget {
  const IntroScreen({
    super.key,
    required this.sound,
    required this.onConnected,
    required this.onOpenBooks,
  });

  /// 수화기를 든 뒤 채팅으로 넘어가기까지의 시간.
  static const connectDelay = Duration(milliseconds: 1050);
  static const phoneLabel = '수화기를 들어 전화를 받으세요';
  static const booksLabel = '내 책';

  static const bodyAsset = 'assets/phone/telephone_body.webp';
  static const handsetAsset = 'assets/phone/telephone_handset.webp';
  static const cordAsset = 'assets/phone/telephone_cord.webp';

  final SoundController sound;
  final VoidCallback onConnected;
  final VoidCallback onOpenBooks;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  /// 화면이 열린 뒤 흐른 시간.
  final _now = ValueNotifier<Duration>(Duration.zero);
  late final Ticker _ticker = createTicker((elapsed) => _now.value = elapsed);

  /// 수화기를 든 순간. null 이면 아직 벨이 울리는 중이다.
  Duration? _pickedAt;
  Timer? _connect;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final asset in const [
      IntroScreen.cordAsset,
      IntroScreen.bodyAsset,
      IntroScreen.handsetAsset,
    ]) {
      precacheImage(AssetImage(asset), context);
    }
  }

  @override
  void dispose() {
    _connect?.cancel();
    _ticker.dispose();
    _now.dispose();
    super.dispose();
  }

  void _answer() {
    if (_pickedAt != null) return;
    widget.sound.playConnection();
    setState(() => _pickedAt = _now.value);
    _connect = Timer(IntroScreen.connectDelay, widget.onConnected);
  }

  double _pickProgress(Duration now, bool reduceMotion) {
    final pickedAt = _pickedAt;
    if (pickedAt == null) return 0;
    if (reduceMotion) return 1;
    final t =
        (now - pickedAt).inMicroseconds / PhoneRig.pickDuration.inMicroseconds;
    return t.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final narrow = MediaQuery.sizeOf(context).width <= 480;

    return ColoredBox(
      color: NCColors.pureWhite,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FocusableActionDetector(
            mouseCursor: SystemMouseCursors.click,
            onShowFocusHighlight: (value) => setState(() => _focused = value),
            actions: {
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  _answer();
                  return null;
                },
              ),
            },
            child: Semantics(
              button: true,
              label: IntroScreen.phoneLabel,
              onTap: _answer,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: _answer,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    border: _focused
                        ? Border.all(color: const Color(0xFF9D697C), width: 2)
                        : null,
                  ),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final width = narrow
                          ? math.min(box.maxWidth * 0.96, 430.0)
                          : math.min(box.maxWidth, 420.0);
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_pickedAt == null && !reduceMotion)
                            _Halos(
                              now: _now,
                              diameter: math.min(box.maxWidth * 0.78, 350),
                            ),
                          ValueListenableBuilder<Duration>(
                            valueListenable: _now,
                            builder: (context, now, _) => _Phone(
                              width: width,
                              pick: _pickProgress(now, reduceMotion),
                              ringSeconds: reduceMotion
                                  ? null
                                  : now.inMicroseconds / 1e6,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          // 인트로에 더한 유일한 요소. 효과음 단추와 같은 모양이다.
          Positioned(
            left: 19,
            bottom: 20,
            child: SafeArea(
              child: _BooksButton(
                // 전화를 받는 중에는 책으로 가지 않는다.
                onPressed: _pickedAt == null ? widget.onOpenBooks : null,
              ),
            ),
          ),
          Positioned(
            right: 19,
            bottom: 20,
            child: SafeArea(child: SoundToggle(sound: widget.sound)),
          ),
        ],
      ),
    );
  }
}

class _BooksButton extends StatelessWidget {
  const _BooksButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: IntroScreen.booksLabel,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: IntroScreen.booksLabel,
        child: Material(
          color: NCColors.pureWhite,
          elevation: 1,
          shadowColor: const Color(0x40000000),
          shape: const CircleBorder(side: BorderSide(color: Color(0xFFDDD9D4))),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: const SizedBox.square(
              dimension: 42,
              child: Icon(
                Icons.menu_book_outlined,
                size: 19,
                color: Color(0xFF574E49),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Phone extends StatelessWidget {
  const _Phone({
    required this.width,
    required this.pick,
    required this.ringSeconds,
  });

  final double width;
  final double pick;
  final double? ringSeconds;

  @override
  Widget build(BuildContext context) {
    final scale = width / PhoneRig.canvas.width;
    final size = PhoneRig.canvas * scale;
    final pose = PhoneRig.pose(
      pick: pick,
      scale: scale,
      ringSeconds: ringSeconds,
    );

    Widget layer(String asset, [Matrix4? transform]) {
      final image = Image.asset(
        asset,
        width: size.width,
        height: size.height,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        excludeFromSemantics: true,
      );
      if (transform == null) return image;
      return Transform(
        transform: transform,
        filterQuality: FilterQuality.medium,
        child: image,
      );
    }

    // 그리는 순서: 코드 → 몸체 → 수화기
    final layers = Stack(
      clipBehavior: Clip.none,
      children: [
        layer(IntroScreen.cordAsset, pose.cord),
        layer(IntroScreen.bodyAsset),
        layer(IntroScreen.handsetAsset, pose.handset),
      ],
    );

    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 전화기 모양을 따라가는 옅은 그림자
          Transform.translate(
            offset: const Offset(0, 14),
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: 12,
                sigmaY: 12,
                tileMode: TileMode.decal,
              ),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Color(0x17000000),
                  BlendMode.srcIn,
                ),
                child: layers,
              ),
            ),
          ),
          layers,
        ],
      ),
    );
  }
}

/// 전화기 주변으로 번지는 점선 파동 두 겹.
class _Halos extends StatelessWidget {
  const _Halos({required this.now, required this.diameter});

  static const _period = 3.4;

  final ValueNotifier<Duration> now;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.square(diameter),
        painter: _HaloPainter(now),
      ),
    );
  }
}

class _HaloPainter extends CustomPainter {
  _HaloPainter(this.now) : super(repaint: now);

  final ValueNotifier<Duration> now;

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = now.value.inMicroseconds / 1e6;
    for (final delay in const [0.0, 1.7]) {
      if (seconds < delay) continue;
      final t = ((seconds - delay) % _Halos._period) / _Halos._period;
      final opacity = t < 0.25
          ? 0.65 * Curves.easeOut.transform(t / 0.25)
          : 0.65 * (1 - Curves.easeOut.transform((t - 0.25) / 0.75));
      final grow = 0.74 + (1.16 - 0.74) * Curves.easeOut.transform(t);
      final radius = size.width / 2 * grow;
      final count = (math.pi * radius).round();
      final center = size.center(Offset.zero);
      canvas.drawPoints(
        PointMode.points,
        List.generate(count, (i) {
          final a = 2 * math.pi * i / count;
          return center + Offset(math.cos(a), math.sin(a)) * radius;
        }),
        Paint()
          ..strokeWidth = grow
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFC9B7B0).withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HaloPainter oldDelegate) =>
      oldDelegate.now != now;
}
