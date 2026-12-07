import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/typography.dart';
import '../../app/look_scope.dart';
import 'call_controller.dart';
import '../../models/chat_message.dart';
import '../../models/look.dart';
import '../stitch/figures.dart' as figures;
import '../stitch/yarn.dart';

/// 통화 화면의 바탕: 안개 낀 저녁 하늘, 필름 입자, 어두운 가장자리.
class FogBackground extends StatelessWidget {
  const FogBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // 설정에서 올린 배경 사진이 있으면 하늘 대신 깔고, 안개·입자·가장자리 그늘은 그 위에 얹는다.
    final photo = LookScope.imageOf(context, LookSlot.sky);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (photo != null)
          Image.memory(
            photo.bytes,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        RepaintBoundary(
          child: CustomPaint(
            painter: _FogPainter(
              LookScope.skyOf(context),
              photo: photo != null,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _FogPainter extends CustomPainter {
  const _FogPainter(this.sky, {this.photo = false});

  /// 설정에서 고른 하늘.
  final ChatSky sky;

  /// 아래에 올린 사진이 깔려 있으면 하늘을 칠하지 않고, 글이 잘 보이게 살짝 어둡게만 한다.
  final bool photo;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    if (photo) {
      canvas.drawRect(area, Paint()..color = const Color(0x40141019));
    } else {
      canvas.drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: sky.colors,
            stops: const [0, 0.35, 0.72, 1],
          ).createShader(area),
      );
    }
    // 아래에서 피어오르는 옅은 안개
    canvas.drawRect(
      area,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 1.1),
          radius: 1.4,
          colors: [
            const Color(0xFFE9E1D6).withValues(alpha: 0.28),
            const Color(0x00E9E1D6),
          ],
        ).createShader(area),
    );
    // 필름 입자. 씨앗값을 고정해서 다시 그려도 흔들리지 않는다.
    final random = math.Random(11);
    final grains = (size.width * size.height / 60).round();
    final light = <Offset>[];
    final dark = <Offset>[];
    for (var i = 0; i < grains; i++) {
      final p = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      (i.isEven ? light : dark).add(p);
    }
    canvas.drawPoints(
      ui.PointMode.points,
      light,
      Paint()
        ..strokeWidth = 1
        ..color = const Color(0x1CFFFFFF),
    );
    canvas.drawPoints(
      ui.PointMode.points,
      dark,
      Paint()
        ..strokeWidth = 1
        ..color = const Color(0x1A1A1420),
    );
    // 오래된 사진처럼 가장자리가 어둡다.
    canvas.drawRect(
      area,
      Paint()
        ..shader = RadialGradient(
          radius: 0.95,
          colors: [
            const Color(0x00000000),
            const Color(0x00000000),
            const Color(0x4A1A1420),
          ],
          stops: const [0, 0.62, 1],
        ).createShader(area),
    );
  }

  @override
  bool shouldRepaint(covariant _FogPainter oldDelegate) =>
      oldDelegate.sky != sky || oldDelegate.photo != photo;
}

/// 언덕 위 바위 곁에 선 사람. 언덕과 바위는 털실로 그리고, 사람은 사용자가 준
/// 캐릭터 그림을 그대로 세운다. 글은 이 사람의 머리 위에서 피어오른다.
class StandingFigure extends StatelessWidget {
  const StandingFigure({super.key});

  static const design = Size(400, 160);

  /// 메인 캐릭터 그림(투명 여백만 잘라 낸 원본, 661×1121).
  static const characterAsset = 'assets/characters/girl_with_book.webp';
  static const _characterAspect = 661 / 1121;

  /// [design] 안에서 캐릭터 그림이 놓이는 자리. 원래 비율을 지키고 발이 언덕에 닿는다.
  static const character = Rect.fromLTWH(
    170,
    headTop,
    (132 - headTop) * _characterAspect,
    132 - headTop,
  );

  /// 머리 꼭대기의 높이(위에서부터, [design] 기준).
  static const headTop = 34.0;

  static final ui.Picture _picture = () {
    final y = Yarn(7);
    const hill = [
      Color(0xFF5E6B45),
      Color(0xFF4F5B3B),
      Color(0xFF6E7A50),
      Color(0xFF55603F),
    ];
    double top(double x) => 118 + math.sin(x / 55) * 7 - math.sin(x / 140) * 9;
    final ground = Path()
      ..addPolygon([
        const Offset(-20, 200),
        for (var x = -20.0; x <= 420; x += 20) Offset(x, top(x)),
        const Offset(420, 200),
      ], true);
    y.contour(ground, top, hill, width: 7, ripple: 3);
    final rock = smooth(const [
      Offset(206, 134),
      Offset(218, 106),
      Offset(250, 98),
      Offset(276, 110),
      Offset(284, 136),
    ], closed: true);
    y.fill(
      rock,
      const [Color(0xFF6B6763), Color(0xFF5B5753), Color(0xFF7B7772)],
      width: 5,
      angle: 0.3,
      shadow: true,
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final stitch in y.stitches) {
      stitch(canvas);
    }
    return recorder.endRecording();
  }();

  /// 털실로 그린 캐릭터. 캐릭터 그림 자리에 발이 닿게, 같은 높이로 세운다. 한 번만 그린다.
  static final _drawn = <Companion, ui.Picture>{};

  static ui.Picture _companion(Companion companion) =>
      _drawn.putIfAbsent(companion, () {
        final y = Yarn(23);
        final feet = Offset(character.center.dx, character.bottom);
        switch (companion) {
          case Companion.rabbit:
            y.place(feet, 0.78, () => figures.rabbit(y, 1));
          case Companion.cat:
            y.place(feet, 0.95, () => figures.cat(y, 0));
          case Companion.girl:
            break;
        }
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        for (final stitch in y.stitches) {
          stitch(canvas);
        }
        return recorder.endRecording();
      });

  @override
  Widget build(BuildContext context) {
    // 설정에서 고른 캐릭터. 기본은 사용자가 준 책 든 소녀 그림이다.
    final companion = LookScope.companionOf(context);
    // 설정에서 올린 캐릭터 사진이 있으면 그 사진을 같은 자리에 세운다.
    final photo = LookScope.imageOf(context, LookSlot.companion);
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: design.aspectRatio,
        child: LayoutBuilder(
          builder: (context, box) {
            final unit = box.maxWidth / design.width;
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _FigurePainter(_picture)),
                ),
                if (photo != null)
                  Positioned(
                    left: character.left * unit,
                    top: character.top * unit,
                    width: character.width * unit,
                    height: character.height * unit,
                    child: Image.memory(
                      photo.bytes,
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.medium,
                    ),
                  )
                else if (companion == Companion.girl)
                  Positioned(
                    left: character.left * unit,
                    top: character.top * unit,
                    width: character.width * unit,
                    height: character.height * unit,
                    child: Image.asset(
                      characterAsset,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                    ),
                  )
                else
                  Positioned.fill(
                    child: CustomPaint(
                      key: ValueKey(companion),
                      painter: _FigurePainter(_companion(companion)),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FigurePainter extends CustomPainter {
  const _FigurePainter(this.picture);

  final ui.Picture picture;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / StandingFigure.design.width)
      ..drawPicture(picture)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _FigurePainter oldDelegate) =>
      oldDelegate.picture != picture;
}

/// 대화가 머리 위로 피어올라 연기처럼 흩어진다.
/// 내가 쓴 글은 색 글씨, 상대의 말은 옅은 회색이다. 오래된 말일수록 높이 올라가 흐려진다.
class RisingWords extends StatefulWidget {
  const RisingWords({super.key, required this.messages, required this.waiting});

  final List<ChatMessage> messages;
  final bool waiting;

  static const userColors = [
    Color(0xFFF6E27F),
    Color(0xFFA6E6EE),
    Color(0xFFF5B3CF),
  ];

  /// AI 의 말. 회색 계열을 지키되 불투명하게 해서 밝은 하늘에서도 또렷하게 읽힌다.
  static const voiceColor = Color(0xFFE9EAEE);

  @override
  State<RisingWords> createState() => _RisingWordsState();
}

class _RisingWordsState extends State<RisingWords>
    with SingleTickerProviderStateMixin {
  final _list = GlobalKey<AnimatedListState>();

  /// 화면에 띄운 말. 가장 최근 것이 앞에 온다.
  late final List<(int, ChatMessage)> _shown = [
    for (final (i, m) in widget.messages.indexed) (i, m),
  ].reversed.toList();
  int _next = 0;

  /// 실이 바람에 흔들린다.
  late final AnimationController _sway = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );

  @override
  void initState() {
    super.initState();
    _next = widget.messages.length;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _sway.stop();
    } else if (!_sway.isAnimating) {
      _sway.repeat();
    }
  }

  @override
  void didUpdateWidget(RisingWords oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = widget.messages;
    // 만들어지는 중인 답은 같은 자리에서 글만 늘어난다(다시 떠오르지 않는다).
    if (_shown.isNotEmpty && current.isNotEmpty) {
      final (n, newest) = _shown.first;
      final last = current.last;
      if (newest.role == ChatRole.assistant &&
          last.role == ChatRole.assistant &&
          !identical(newest, last) &&
          !current.any((m) => identical(m, newest)) &&
          !_shown.any((s) => identical(s.$2, last))) {
        _shown[0] = (n, last);
      }
    }
    // 보내지 못해 거둬진 말은 연기처럼 사라진다.
    for (var i = _shown.length - 1; i >= 0; i--) {
      final (n, message) = _shown[i];
      if (current.any((m) => identical(m, message))) continue;
      _shown.removeAt(i);
      _list.currentState?.removeItem(
        i,
        (context, animation) => _line(n, message, animation, i),
        duration: const Duration(milliseconds: 400),
      );
    }
    for (final message in current) {
      if (_shown.any((s) => identical(s.$2, message))) continue;
      _shown.insert(0, (_next++, message));
      _list.currentState?.insertItem(
        0,
        duration: const Duration(milliseconds: 900),
      );
    }
  }

  @override
  void dispose() {
    _sway.dispose();
    super.dispose();
  }

  Widget _line(
    int n,
    ChatMessage message,
    Animation<double> animation,
    int index,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return SizeTransition(
      sizeFactor: curved,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        // 높이 올라간 말일수록 흐려진다.
        opacity: math.max(0.18, 1 - index * 0.14),
        duration: const Duration(milliseconds: 600),
        child: RisingLine(
          number: n,
          message: message,
          entrance: curved,
          sway: _sway,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _ThreadPainter(_sway))),
        // 위로 갈수록 연기처럼 사라진다.
        ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0xFF000000)],
            stops: [0, 0.32],
          ).createShader(rect),
          child: Semantics(
            liveRegion: true,
            child: AnimatedList(
              key: _list,
              reverse: true,
              padding: const EdgeInsets.fromLTRB(28, 80, 28, 6),
              initialItemCount: _shown.length,
              itemBuilder: (context, index, animation) {
                final (n, message) = _shown[index];
                return _line(n, message, animation, index);
              },
            ),
          ),
        ),
        // 답이 보이기 시작하면 숨 고르는 표시는 거둔다. 첫 메시지 대기 안내는 답이 아니다.
        if (widget.waiting &&
            (widget.messages.isEmpty ||
                widget.messages.last.role == ChatRole.user ||
                widget.messages.last.text == CallController.wakeNotice))
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(child: _Breath()),
          ),
      ],
    );
  }
}

/// 한 마디. 처음에는 흐릿한 연기였다가 또렷해지며 떠오른다.
class RisingLine extends StatelessWidget {
  const RisingLine({
    super.key,
    required this.number,
    required this.message,
    required this.entrance,
    required this.sway,
  });

  final int number;
  final ChatMessage message;
  final Animation<double> entrance;
  final Animation<double> sway;

  @override
  Widget build(BuildContext context) {
    final mine = message.role == ChatRole.user;
    final color = mine
        ? RisingWords.userColors[number % RisingWords.userColors.length]
        : RisingWords.voiceColor;
    final text = Text(
      message.text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: NCFonts.chat,
        fontSize: mine ? 20 : 17,
        height: 1.45,
        fontWeight: mine ? FontWeight.w700 : FontWeight.w400,
        color: color,
        // 사용자의 말은 제 빛으로 번지고, AI 의 말은 어두운 그늘을 둘러 배경과 떨어져 보이게 한다.
        shadows: mine
            ? [
                Shadow(color: color.withValues(alpha: 0.55), blurRadius: 14),
                const Shadow(
                  color: Color(0x33201828),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ]
            : const [
                Shadow(color: Color(0x8C1E1A26), blurRadius: 10),
                Shadow(
                  color: Color(0x991E1A26),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
      ),
    );
    // 말마다 실을 따라 좌우로 엇갈린다.
    final side = math.sin(number * 1.9) * 46;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: AnimatedBuilder(
        animation: Listenable.merge([entrance, sway]),
        child: LayoutBuilder(
          builder: (context, box) => ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.min(270, box.maxWidth - 2 * (side.abs() + 10)),
            ),
            child: text,
          ),
        ),
        builder: (context, child) {
          final t = entrance.value;
          final drift = math.sin(sway.value * math.pi * 2 + number) * 7;
          final blur = (1 - t) * 7;
          Widget line = Transform.translate(
            offset: Offset(side + drift, (1 - t) * 26),
            child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
          );
          if (blur > 0.3) {
            line = ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: line,
            );
          }
          return Center(child: line);
        },
      ),
    );
  }
}

/// 머리 위에서 하늘로 이어지는 분홍 실.
class _ThreadPainter extends CustomPainter {
  _ThreadPainter(this.sway) : super(repaint: sway);

  final Animation<double> sway;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = sway.value * math.pi * 2;
    final path = Path()..moveTo(size.width / 2, size.height);
    for (var v = size.height; v >= 0; v -= 6) {
      final rise = 1 - v / size.height;
      final reach = 14 + rise * 70;
      path.lineTo(size.width / 2 + math.sin(v / 46 + phase) * reach, v);
    }
    final fade = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0xCCE2669E), Color(0x66E2669E), Color(0x00E2669E)],
          stops: [0, 0.6, 1],
        ).createShader(fade),
    );
  }

  @override
  bool shouldRepaint(covariant _ThreadPainter oldDelegate) => false;
}

/// 답을 기다리는 동안 머리 위에서 숨처럼 피어오르는 점.
class _Breath extends StatefulWidget {
  const _Breath();

  @override
  State<_Breath> createState() => _BreathState();
}

class _BreathState extends State<_Breath> with SingleTickerProviderStateMixin {
  late final AnimationController _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && !_beat.isAnimating) {
      _beat.repeat();
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '답변을 기다리는 중',
      child: AnimatedBuilder(
        animation: _beat,
        builder: (context, _) => SizedBox(
          width: 60,
          height: 40,
          child: Stack(
            children: [
              for (var i = 0; i < 3; i++)
                () {
                  final t = (_beat.value + i / 3) % 1;
                  return Positioned(
                    left: 24 + math.sin(t * math.pi * 2 + i) * 8,
                    bottom: t * 32,
                    child: Opacity(
                      opacity: math.sin(t * math.pi).clamp(0.0, 1.0) * 0.8,
                      child: Container(
                        width: 7 + t * 5,
                        height: 7 + t * 5,
                        decoration: const BoxDecoration(
                          color: RisingWords.voiceColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  );
                }(),
            ],
          ),
        ),
      ),
    );
  }
}
