import 'dart:math' as math;
import 'dart:ui';

import 'palette.dart';
import 'yarn.dart';

/// 사물. 원점은 바닥 가운데이고 위쪽이 음수다.

Path box(double l, double t, double r, double b, [double round = 6]) =>
    Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(round)));

Path ring(Offset center, double radius) =>
    Path()..addOval(Rect.fromCircle(center: center, radius: radius));

void cup(Yarn y) {
  y.cord(ring(const Offset(30, -32), 13), Wool.rose, 6);
  final body = smooth(const [
    Offset(-27, -54),
    Offset(27, -54),
    Offset(23, -8),
    Offset(0, 0),
    Offset(-23, -8),
  ], closed: true);
  y.fill(
    body,
    [Wool.rose, Wool.blush, darken(Wool.rose, 0.08)],
    width: 5,
    shadow: true,
    edge: Wool.berry,
  );
  y.coil(
    const Offset(0, -54),
    24,
    [Wool.trunk[0], Wool.trunk[2]],
    width: 4.5,
    squash: 0.3,
  );
  for (final x in const [-10.0, 7.0]) {
    y.cord(
      smooth([
        Offset(x, -64),
        Offset(x + 8, -78),
        Offset(x - 4, -92),
        Offset(x + 6, -106),
      ]),
      Wool.cream,
      4,
    );
  }
}

void cake(Yarn y) {
  y.fill(
    box(-52, -40, 52, 0),
    const [Wool.cream, Wool.white],
    width: 5,
    shadow: true,
    edge: Wool.blush,
  );
  y.fill(
    box(-38, -74, 38, -38),
    [Wool.blush, lighten(Wool.blush, 0.2)],
    width: 5,
    edge: Wool.rose,
  );
  for (final x in const [-38.0, -13.0, 13.0, 38.0]) {
    y.rosette(Offset(x, -40), 8, Wool.rose);
  }
  y.cord(smooth(const [Offset(0, -74), Offset(0, -100)]), Wool.cornflower, 7);
  y.knot(const Offset(0, -110), 7, Wool.butter);
  y.knot(const Offset(-20, -78), 6, Wool.red);
  y.knot(const Offset(20, -78), 6, Wool.red);
}

void food(Yarn y) {
  y.cord(smooth(const [Offset(20, -40), Offset(52, -88)]), Wool.trunk[1], 4);
  y.cord(smooth(const [Offset(28, -40), Offset(62, -82)]), Wool.trunk[1], 4);
  y.coil(const Offset(-16, -40), 20, const [Wool.peach, Wool.butter], width: 5);
  y.coil(const Offset(14, -42), 21, const [Wool.cream, Wool.butter], width: 5);
  y.knot(const Offset(-4, -58), 5, Wool.youngLeaf[0]);
  y.knot(const Offset(-24, -52), 5, Wool.red);
  final bowl = Path()
    ..moveTo(-50, -36)
    ..quadraticBezierTo(-48, 0, 0, 0)
    ..quadraticBezierTo(48, 0, 50, -36)
    ..close();
  y.fill(bowl, Wool.roofBlue, width: 5, shadow: true, edge: Wool.white);
}

void gift(Yarn y) {
  y.fill(
    box(-40, -70, 40, 0),
    Wool.roofRose,
    width: 6,
    angle: math.pi / 2,
    shadow: true,
  );
  y.fill(box(-46, -84, 46, -66), [
    Wool.berry,
    darken(Wool.berry, 0.1),
  ], width: 6);
  y.cord(smooth(const [Offset(0, -84), Offset(0, 0)]), Wool.butter, 9);
  y.leaf(const Offset(0, -86), -2.5, 32, Wool.butter, fat: 0.35);
  y.leaf(const Offset(0, -86), -0.64, 32, Wool.butter, fat: 0.35);
  y.knot(const Offset(0, -88), 7, Wool.roofGold[1]);
}

void book(Yarn y) {
  y.fill(
    polygon(const [
      Offset(-68, -4),
      Offset(68, -4),
      Offset(64, -66),
      Offset(-64, -66),
    ]),
    Wool.roofBlue,
    width: 5,
    shadow: true,
  );
  for (final side in const [-1.0, 1.0]) {
    final page = polygon([
      Offset(-60 * side, -10),
      Offset(-3 * side, -4),
      Offset(-3 * side, -58),
      Offset(-56 * side, -68),
    ]);
    y.fill(page, const [Wool.cream, Wool.white], width: 4, angle: -0.12 * side);
    for (var i = 0; i < 4; i++) {
      final v = -20.0 - i * 10;
      y.cord(
        smooth([Offset(-12 * side, v), Offset(-48 * side, v - 6)]),
        Wool.trunk[2],
        2.4,
      );
    }
  }
  y.cord(smooth(const [Offset(0, -60), Offset(0, -4)]), Wool.trunk[1], 4);
}

void laptop(Yarn y) {
  y.fill(
    box(-50, -88, 50, -14, 4),
    [Wool.ink, darken(Wool.ink, 0.1)],
    width: 5,
    shadow: true,
  );
  y.fill(box(-42, -80, 42, -22, 2), Wool.sky, width: 4, angle: 0.4, wave: 3);
  y.fill(
    polygon(const [
      Offset(-64, 0),
      Offset(64, 0),
      Offset(52, -16),
      Offset(-52, -16),
    ]),
    Wool.stone,
    width: 5,
    edge: Wool.greySwirl[0],
  );
}

void phone(Yarn y) {
  y.fill(
    box(-19, -74, 19, 0, 9),
    [Wool.ink, darken(Wool.ink, 0.1)],
    width: 4.5,
    shadow: true,
  );
  y.fill(box(-13, -64, 13, -12, 3), Wool.sky, width: 3.6, angle: 0.5);
  y.knot(const Offset(0, -6), 3.5, Wool.greySwirl[1]);
}

void flowers(Yarn y) {
  for (var i = 0; i < 3; i++) {
    final x = -36.0 + i * 36 + y.jitter(6);
    final top = Offset(x + y.jitter(10), -86 - y.between(0, 40));
    y.cord(
      smooth([
        Offset(x, 0),
        Offset((x + top.dx) / 2 + y.jitter(8), top.dy / 2),
        top,
      ]),
      Wool.leaves[1],
      5,
    );
    y.leaf(
      Offset(x, -24 - i * 6.0),
      i.isEven ? -2.3 : -0.8,
      30,
      Wool.leaves[0],
    );
    y.flower(top, 24, y.pick(Wool.flowers), Wool.butter, petals: 5 + i % 2);
  }
}

void roundTree(Yarn y) {
  y.ribbon(
    smooth(const [Offset(0, 0), Offset(3, -40), Offset(0, -80)]),
    (t) => 10 - t * 3,
    Wool.trunk,
    width: 6,
  );
  y.coil(const Offset(0, -118), 52, Wool.leaves, width: 8);
  for (final at in const [Offset(-42, -92), Offset(40, -96), Offset(4, -160)]) {
    y.coil(at, 26, [Wool.leaves[2], Wool.leaves[3]], width: 7);
  }
}

/// 벽과 지붕이 있는 집. 원점은 바닥 가운데.
void house(
  Yarn y,
  double width,
  double height,
  List<Color> roof, {
  bool lit = false,
  bool chimney = true,
}) {
  final half = width / 2;
  if (chimney) {
    y.fill(
      box(half * 0.35, -height - height * 0.6, half * 0.62, -height, 2),
      Wool.trunk,
      width: 5,
    );
    for (var i = 0; i < 3; i++) {
      y.cord(
        smooth([
          Offset(half * 0.48, -height * 1.66 - i * 4),
          Offset(half * 0.62, -height * 1.9 - i * 12),
          Offset(half * 0.4, -height * 2.1 - i * 16),
          Offset(half * 0.66, -height * 2.32 - i * 18),
        ]),
        Wool.cloud[i % 3],
        5,
      );
    }
  }
  y.fill(
    box(-half, -height, half, 0, 3),
    Wool.stone,
    width: 6,
    angle: math.pi / 2,
    shadow: true,
    edge: Wool.stone[1],
  );
  y.fill(
    polygon([
      Offset(-half - 16, -height + 6),
      Offset(0, -height - height * 0.72),
      Offset(half + 16, -height + 6),
    ]),
    roof,
    width: 6,
    angle: 0.55,
    shadow: true,
    edge: darken(roof.first, 0.15),
  );
  final light = lit ? Wool.butter : Wool.window;
  final pane = math.min(18.0, width * 0.14);
  for (final x in [-half * 0.55, half * 0.55]) {
    y.fill(
      box(x - pane, -height * 0.72, x + pane, -height * 0.72 + pane * 1.8, 2),
      [light, lighten(light, 0.15)],
      width: 4,
      angle: math.pi / 2,
      edge: Wool.white,
    );
  }
  y.fill(
    box(-pane * 0.85, -height * 0.5, pane * 0.85, 0, pane),
    [Wool.door, darken(Wool.door, 0.1)],
    width: 4.5,
    angle: math.pi / 2,
  );
  y.knot(Offset(pane * 0.45, -height * 0.22), 3, Wool.butter);
}

void bus(Yarn y) {
  y.fill(box(-84, -76, 84, -12, 12), Wool.roofGold, width: 6, shadow: true);
  for (var i = 0; i < 4; i++) {
    final x = -66.0 + i * 38;
    y.fill(box(x, -66, x + 28, -42, 3), Wool.sky, width: 4, angle: 0.5);
  }
  y.cord(smooth(const [Offset(-84, -30), Offset(84, -30)]), Wool.rose, 6);
  for (final x in const [-50.0, 50.0]) {
    y.coil(Offset(x, -12), 15, const [Wool.ink, Color(0xFF5A4C48)], width: 5);
  }
}

void car(Yarn y) {
  y.fill(
    polygon(const [
      Offset(-38, -40),
      Offset(-24, -70),
      Offset(26, -70),
      Offset(44, -40),
    ]),
    Wool.roofRose,
    width: 6,
    shadow: true,
  );
  y.fill(box(-68, -44, 68, -12, 12), Wool.roofRose, width: 6, shadow: true);
  y.fill(
    polygon(const [
      Offset(-30, -44),
      Offset(-20, -64),
      Offset(-2, -64),
      Offset(-2, -44),
    ]),
    Wool.sky,
    width: 4,
  );
  y.fill(
    polygon(const [
      Offset(4, -44),
      Offset(4, -64),
      Offset(22, -64),
      Offset(36, -44),
    ]),
    Wool.sky,
    width: 4,
  );
  for (final x in const [-40.0, 40.0]) {
    y.coil(Offset(x, -12), 15, const [Wool.ink, Color(0xFF5A4C48)], width: 5);
  }
  y.knot(const Offset(64, -32), 5, Wool.butter);
}

void bicycle(Yarn y) {
  for (final x in const [-38.0, 38.0]) {
    y.cord(ring(Offset(x, -26), 24), Wool.ink, 5);
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 4;
      y.cord(
        smooth([Offset(x, -26) + polar(a, 22), Offset(x, -26) - polar(a, 22)]),
        Wool.greySwirl[1],
        1.8,
      );
    }
  }
  final frame = Wool.cornflower;
  y.cord(
    smooth(const [
      Offset(-38, -26),
      Offset(-8, -26),
      Offset(16, -58),
      Offset(-20, -58),
      Offset(-38, -26),
    ]),
    frame,
    5,
  );
  y.cord(smooth(const [Offset(-8, -26), Offset(-22, -66)]), frame, 5);
  y.cord(smooth(const [Offset(38, -26), Offset(22, -76)]), frame, 5);
  y.cord(smooth(const [Offset(12, -78), Offset(32, -76)]), Wool.ink, 5);
  y.fill(box(-34, -74, -10, -64, 5), [Wool.trunk[1]], width: 4);
}

/// 펼친 우산. 원점은 손잡이 끝, [height] 위에 덮개가 있다.
void umbrella(Yarn y, double width, double height) {
  final top = -height;
  y.cord(
    smooth([Offset(0, top), Offset(0, -12), Offset(6, -2), Offset(14, -6)]),
    Wool.trunk[1],
    6,
  );
  final canopy = Path()
    ..addArc(
      Rect.fromCenter(
        center: Offset(0, top),
        width: width,
        height: width * 0.72,
      ),
      math.pi,
      math.pi,
    )
    ..close();
  y.fill(
    canopy,
    Wool.roofRose,
    width: 7,
    angle: math.pi / 2,
    wave: 4,
    shadow: true,
  );
  for (var i = 0; i <= 6; i++) {
    final a = math.pi + i / 6 * math.pi;
    final edge =
        Offset(0, top) +
        Offset(math.cos(a) * width / 2, math.sin(a) * width * 0.36);
    y.cord(
      smooth([
        Offset(0, top - width * 0.36),
        (Offset(0, top - width * 0.36) + edge) / 2,
        edge,
      ]),
      Wool.blush,
      4,
    );
  }
  for (var i = 0; i < 6; i++) {
    final left = -width / 2 + i * width / 6;
    y.cord(
      smooth([
        Offset(left, top),
        Offset(left + width / 12, top + 10),
        Offset(left + width / 6, top),
      ]),
      Wool.berry,
      4,
    );
  }
  y.knot(Offset(0, top - width * 0.37), 6, Wool.butter);
}

void ball(Yarn y) {
  y.coil(const Offset(0, -24), 24, const [
    Wool.white,
    Wool.rose,
    Wool.white,
    Wool.cornflower,
  ], width: 6);
}

void heart(Yarn y) {
  final shape = Path()
    ..moveTo(0, 0)
    ..cubicTo(-46, -28, -36, -70, 0, -50)
    ..cubicTo(36, -70, 46, -28, 0, 0)
    ..close();
  y.fill(
    shape,
    Wool.roofRose,
    width: 5,
    angle: 0.6,
    shadow: true,
    edge: Wool.berry,
  );
}

void note(Yarn y) {
  const color = Wool.lilac;
  y.knot(const Offset(-8, -10), 10, color);
  y.knot(const Offset(26, -18), 10, color);
  y.cord(smooth(const [Offset(1, -12), Offset(1, -62)]), color, 5);
  y.cord(smooth(const [Offset(35, -20), Offset(35, -70)]), color, 5);
  y.cord(
    smooth(const [Offset(1, -62), Offset(18, -70), Offset(35, -70)]),
    darken(color, 0.15),
    8,
  );
}

void bed(Yarn y) {
  y.ribbon(
    smooth(const [Offset(-78, 0), Offset(-78, -96)]),
    (t) => 7,
    Wool.trunk,
    width: 5,
  );
  y.ribbon(
    smooth(const [Offset(78, 0), Offset(78, -60)]),
    (t) => 7,
    Wool.trunk,
    width: 5,
  );
  y.fill(
    box(-74, -44, 74, -12, 4),
    const [Wool.cream, Wool.white],
    width: 5,
    shadow: true,
  );
  y.coil(
    const Offset(-48, -50),
    22,
    const [Wool.white, Wool.cream],
    width: 5,
    squash: 0.5,
  );
  y.fill(
    polygon(const [
      Offset(-26, -50),
      Offset(74, -46),
      Offset(74, -10),
      Offset(-26, -14),
    ]),
    const [Wool.blush, Wool.rose, Wool.cream],
    width: 6,
    angle: 1.1,
    edge: Wool.berry,
  );
}

void balloon(Yarn y) {
  y.cord(
    smooth(const [
      Offset(0, -60),
      Offset(-8, -40),
      Offset(6, -20),
      Offset(-2, 0),
    ]),
    Wool.greySwirl[1],
    2.5,
  );
  y.fill(
    Path()..addOval(
      Rect.fromCenter(center: const Offset(0, -98), width: 54, height: 68),
    ),
    Wool.roofRose,
    width: 5,
    angle: math.pi / 2,
    bend: 10,
    shadow: true,
    edge: Wool.berry,
  );
  y.knot(const Offset(0, -62), 4.5, Wool.berry);
}
