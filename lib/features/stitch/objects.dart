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

/// 밥 한 그릇. [variant] 에 따라 그릇 색과 반찬이 달라진다.
void food(Yarn y, [int variant = 0]) {
  y.cord(smooth(const [Offset(20, -40), Offset(52, -88)]), Wool.trunk[1], 4);
  y.cord(smooth(const [Offset(28, -40), Offset(62, -82)]), Wool.trunk[1], 4);
  if (variant % 3 == 2) {
    // 비빔밥: 나물을 둥글게 올린다.
    y.coil(
      const Offset(0, -42),
      30,
      const [Wool.cream, Wool.white],
      width: 5,
      squash: 0.45,
    );
    for (final (at, c) in [
      (const Offset(-20, -46), Wool.youngLeaf[0]),
      (const Offset(-4, -50), Wool.peach),
      (const Offset(14, -46), Wool.butter),
      (const Offset(4, -40), Wool.red),
    ]) {
      y.knot(at, 7, c);
    }
  } else {
    y.coil(const Offset(-16, -40), 20, const [
      Wool.peach,
      Wool.butter,
    ], width: 5);
    y.coil(const Offset(14, -42), 21, const [
      Wool.cream,
      Wool.butter,
    ], width: 5);
    y.knot(const Offset(-4, -58), 5, Wool.youngLeaf[0]);
    y.knot(const Offset(-24, -52), 5, Wool.red);
  }
  final bowl = Path()
    ..moveTo(-50, -36)
    ..quadraticBezierTo(-48, 0, 0, 0)
    ..quadraticBezierTo(48, 0, 50, -36)
    ..close();
  final colors = [Wool.roofBlue, Wool.roofRose, Wool.stone][variant % 3];
  y.fill(bowl, colors, width: 5, shadow: true, edge: Wool.white);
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

// ── 2026-12-07 사용자 요청: 음식 종류와 모양을 다양하게, 자유 요청의 물건 ──

Path _ellipse(double x, double y, double rx, double ry) => Path()
  ..addOval(
    Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
  );

const _plate = [Wool.white, Wool.cream];
const _sauce = [Color(0xFFD2452F), Color(0xFFB8382A), Color(0xFFE0603F)];
const _riceCake = Color(0xFFF6E7CF);
const _seaweed = [Color(0xFF2B3329), Color(0xFF1E241D), Color(0xFF3A4437)];
const _crust = [Color(0xFFD39A55), Color(0xFFBF8443), Color(0xFFE2B06F)];
const _fried = [Color(0xFFC98A3C), Color(0xFFB2742E), Color(0xFFDDA153)];

/// 손에 들거나 접시에 놓는 것. 모르는 이름이면 그냥 밥 한 그릇이다.
/// [variant] 는 같은 이름이라도 모양을 조금씩 다르게 할 때 쓴다(그릇 색 등).
void handItem(Yarn y, String name, [int variant = 0]) => switch (name) {
  'cup' => cup(y),
  'cake' => cake(y),
  'gift' => gift(y),
  'book' => book(y),
  'laptop' => laptop(y),
  'phone' => phone(y),
  'ball' => ball(y),
  'flower' => flowers(y),
  'tumbler' => tumbler(y, variant),
  'tteokbokki' => tteokbokki(y),
  'gimbap' => gimbap(y),
  'noodles' => noodles(y, variant),
  'pizza' => pizza(y),
  'burger' => burger(y),
  'chicken' => chicken(y),
  'sushi' => sushi(y),
  'stew' => stew(y),
  'bread' => bread(y),
  'icecream' => icecream(y, variant),
  'donut' => donut(y, variant),
  'fruit' => fruit(y, variant),
  _ => food(y, variant),
};

/// 손에 들 수 있는 것의 이름.
const handItems = {
  'cup',
  'cake',
  'food',
  'gift',
  'book',
  'laptop',
  'phone',
  'ball',
  'tumbler', //
  'tteokbokki', 'gimbap', 'noodles', 'pizza', 'burger', 'chicken', 'sushi',
  'stew', 'bread', 'icecream', 'donut', 'fruit',
};

void tteokbokki(Yarn y) {
  y.fill(
    _ellipse(0, -14, 60, 16),
    _plate,
    width: 5,
    shadow: true,
    edge: Wool.stone[1],
  );
  y.fill(_ellipse(0, -20, 48, 12), _sauce, width: 5, angle: 0.1);
  // 길쭉한 떡
  for (final (x, dy, tilt) in const [
    (-30.0, -22.0, 10.0),
    (-8.0, -30.0, -8.0),
    (14.0, -22.0, 12.0),
    (30.0, -32.0, -6.0),
    (-20.0, -36.0, 4.0),
  ]) {
    y.cord(
      smooth([Offset(x - 12, dy + tilt / 2), Offset(x + 12, dy - tilt / 2)]),
      _riceCake,
      10,
    );
    y.cord(
      smooth([
        Offset(x - 8, dy + tilt / 2 - 3),
        Offset(x + 6, dy - tilt / 2 - 3),
      ]),
      _sauce[2],
      3,
    );
  }
  // 세모 어묵과 파
  y.fill(
    polygon(const [Offset(-4, -44), Offset(14, -46), Offset(6, -30)]),
    const [Color(0xFFE2B877), Color(0xFFCFA05C)],
    width: 4,
  );
  y.knot(const Offset(-36, -30), 4, Wool.youngLeaf[0]);
  y.knot(const Offset(24, -40), 4, Wool.youngLeaf[1]);
  // 꼬치
  y.cord(smooth(const [Offset(36, -26), Offset(62, -70)]), Wool.trunk[0], 3);
}

void gimbap(Yarn y) {
  y.fill(
    _ellipse(0, -12, 62, 14),
    const [Color(0xFF9BB38A), Color(0xFF86A076)],
    width: 5,
    shadow: true,
  );
  for (var i = 0; i < 5; i++) {
    final c = Offset(-44 + i * 22.0, -26 - (i.isOdd ? 6 : 0));
    y.fill(ring(c, 12), _seaweed, width: 4);
    y.fill(ring(c, 8.5), const [Wool.white, Wool.cream], width: 3.5);
    y.knot(c + const Offset(-2.5, -2), 2.4, Wool.butter);
    y.knot(c + const Offset(2.5, -1), 2.4, Wool.peach);
    y.knot(c + const Offset(0, 3), 2.4, Wool.youngLeaf[0]);
  }
}

void noodles(Yarn y, [int variant = 0]) {
  final broth = variant.isEven
      ? const [Color(0xFFE08A3E), Color(0xFFD0742E)] // 라면
      : const [Color(0xFFE9D7B5), Color(0xFFDCC59E)]; // 맑은 국수
  final bowl = Path()
    ..moveTo(-54, -40)
    ..quadraticBezierTo(-50, 0, 0, 0)
    ..quadraticBezierTo(50, 0, 54, -40)
    ..close();
  y.fill(_ellipse(0, -40, 52, 10), broth, width: 4);
  for (var i = 0; i < 4; i++) {
    final x = -34.0 + i * 20;
    y.cord(
      smooth([
        Offset(x, -38),
        Offset(x + 6, -46),
        Offset(x + 12, -38),
        Offset(x + 18, -46),
      ]),
      Wool.butter,
      3.6,
    );
  }
  y.knot(const Offset(-16, -44), 6, Wool.white); // 달걀
  y.knot(const Offset(-16, -44), 3, Wool.butter);
  y.knot(const Offset(20, -44), 3.5, Wool.youngLeaf[0]);
  y.fill(
    bowl,
    variant.isEven ? Wool.roofRose : Wool.roofBlue,
    width: 5,
    shadow: true,
    edge: Wool.white,
  );
  // 젓가락
  y.cord(smooth(const [Offset(10, -48), Offset(54, -104)]), Wool.trunk[1], 4);
  y.cord(smooth(const [Offset(18, -46), Offset(64, -98)]), Wool.trunk[1], 4);
}

void pizza(Yarn y) {
  final slice = polygon(const [
    Offset(-46, -18),
    Offset(46, -18),
    Offset(0, -100),
  ]);
  y.fill(
    slice,
    const [Color(0xFFF2CB62), Color(0xFFE8B94B)],
    width: 5,
    angle: math.pi / 2,
    shadow: true,
  );
  y.ribbon(
    smooth(const [Offset(-48, -14), Offset(0, -6), Offset(48, -14)]),
    (t) => 8,
    _crust,
    width: 5,
  );
  for (final at in const [
    Offset(-14, -36),
    Offset(14, -40),
    Offset(0, -64),
    Offset(-24, -24),
  ]) {
    y.knot(at, 7, Wool.red);
  }
  y.knot(const Offset(18, -26), 3, Wool.youngLeaf[0]);
}

void burger(Yarn y) {
  y.fill(box(-46, -22, 46, 0, 10), _crust, width: 5, shadow: true);
  y.fill(box(-50, -40, 50, -24, 8), const [
    Color(0xFF6B4430),
    Color(0xFF583624),
  ], width: 5);
  y.fill(
    polygon(const [
      Offset(-46, -44),
      Offset(46, -44),
      Offset(30, -34),
      Offset(-30, -34),
    ]),
    const [Wool.butter],
    width: 4,
  );
  y.ribbon(
    smooth(const [
      Offset(-52, -46),
      Offset(-26, -52),
      Offset(0, -44),
      Offset(26, -52),
      Offset(52, -46),
    ]),
    (t) => 5,
    Wool.youngLeaf,
    width: 4,
  );
  final bun = Path()
    ..moveTo(-48, -50)
    ..quadraticBezierTo(-46, -100, 0, -100)
    ..quadraticBezierTo(46, -100, 48, -50)
    ..close();
  y.fill(bun, _crust, width: 5, angle: math.pi / 2, shadow: true);
  for (final at in const [
    Offset(-18, -80),
    Offset(4, -88),
    Offset(22, -74),
    Offset(-4, -70),
  ]) {
    y.knot(at, 2.4, Wool.cream);
  }
}

void chicken(Yarn y) {
  y.fill(
    _ellipse(0, -12, 60, 14),
    _plate,
    width: 5,
    shadow: true,
    edge: Wool.stone[1],
  );
  for (final (x, tilt) in const [(-18.0, -0.5), (20.0, 0.4)]) {
    y.cord(smooth([Offset(x, -30), Offset(x + 26 * tilt, -72)]), Wool.white, 7);
    y.knot(Offset(x + 26 * tilt - 4, -76), 6, Wool.white);
    y.knot(Offset(x + 26 * tilt + 4, -74), 6, Wool.white);
    y.fill(_ellipse(x, -30, 22, 16), _fried, width: 4.5, angle: tilt);
  }
}

void sushi(Yarn y) {
  y.fill(box(-62, -18, 62, -4, 4), Wool.trunk, width: 5, shadow: true);
  for (final (x, fish) in const [
    (-30.0, [Color(0xFFF08E64), Color(0xFFE47A52)]),
    (30.0, [Color(0xFFF4C35E), Color(0xFFE7B048)]),
  ]) {
    y.fill(box(x - 24, -42, x + 24, -18, 10), const [
      Wool.white,
      Wool.cream,
    ], width: 4);
    y.fill(box(x - 27, -52, x + 27, -38, 8), fish, width: 4, angle: 0.4);
    y.cord(smooth([Offset(x - 12, -50), Offset(x - 4, -40)]), Wool.white, 2.4);
    y.cord(smooth([Offset(x + 4, -50), Offset(x + 12, -40)]), Wool.white, 2.4);
  }
}

void stew(Yarn y) {
  // 뚝배기
  final pot = Path()
    ..moveTo(-52, -44)
    ..quadraticBezierTo(-50, 0, 0, 0)
    ..quadraticBezierTo(50, 0, 52, -44)
    ..close();
  y.fill(_ellipse(0, -44, 50, 10), _sauce, width: 4);
  y.fill(box(-22, -52, -6, -40, 2), const [Wool.white], width: 3.5); // 두부
  y.fill(box(6, -50, 22, -38, 2), const [Wool.white], width: 3.5);
  y.knot(const Offset(-30, -46), 3.5, Wool.youngLeaf[0]);
  y.knot(const Offset(32, -44), 3.5, Wool.youngLeaf[1]);
  y.fill(
    pot,
    const [Color(0xFF4E3A33), Color(0xFF3E2D28), Color(0xFF5E463E)],
    width: 5,
    shadow: true,
  );
  for (final x in const [-14.0, 12.0]) {
    y.cord(
      smooth([
        Offset(x, -58),
        Offset(x + 8, -72),
        Offset(x - 4, -86),
        Offset(x + 6, -100),
      ]),
      Wool.cream,
      3.6,
    );
  }
}

void bread(Yarn y) {
  final loaf = smooth(const [
    Offset(-58, -12),
    Offset(-40, -52),
    Offset(0, -64),
    Offset(40, -52),
    Offset(58, -12),
    Offset(0, -4),
  ], closed: true);
  y.fill(
    loaf,
    _crust,
    width: 5,
    angle: 0.2,
    shadow: true,
    edge: darken(_crust[1], 0.15),
  );
  for (final x in const [-26.0, 0.0, 26.0]) {
    y.cord(smooth([Offset(x - 6, -22), Offset(x + 4, -52)]), _crust[1], 4);
  }
}

void icecream(Yarn y, [int variant = 0]) {
  final cone = polygon(const [Offset(-22, -56), Offset(22, -56), Offset(0, 0)]);
  y.fill(
    cone,
    const [Color(0xFFD9A76A), Color(0xFFC9935A)],
    width: 4,
    angle: 0.8,
    shadow: true,
  );
  y.cord(
    smooth(const [Offset(-14, -46), Offset(8, -18)]),
    const Color(0xFFB57F48),
    2.4,
  );
  y.cord(
    smooth(const [Offset(14, -46), Offset(-8, -18)]),
    const Color(0xFFB57F48),
    2.4,
  );
  final scoops = variant.isEven
      ? const [Wool.blush, Color(0xFFBFE0CF)] // 딸기·민트
      : const [Wool.cream, Color(0xFF8A5A43)]; // 바닐라·초코
  y.coil(const Offset(0, -64), 20, [
    scoops[0],
    lighten(scoops[0], 0.1),
  ], width: 4.5);
  y.coil(const Offset(0, -92), 17, [
    scoops[1],
    lighten(scoops[1], 0.1),
  ], width: 4.5);
}

void donut(Yarn y, [int variant = 0]) {
  y.fill(ring(const Offset(0, -34), 32), _crust, width: 5, shadow: true);
  final icing = variant.isEven ? Wool.blush : const Color(0xFF8A5A43);
  y.coil(const Offset(0, -36), 28, [icing, lighten(icing, 0.08)], width: 5);
  y.fill(ring(const Offset(0, -36), 10), const [Wool.cream], width: 4);
  for (final (at, c) in const [
    (Offset(-18, -46), Wool.butter),
    (Offset(16, -50), Wool.cornflower),
    (Offset(-20, -24), Wool.white),
    (Offset(20, -26), Wool.lilac),
  ]) {
    y.cord(smooth([at, at + const Offset(5, -3)]), c, 2.6);
  }
}

void fruit(Yarn y, [int variant = 0]) {
  if (variant.isEven) {
    // 사과
    y.fill(
      ring(const Offset(0, -36), 32),
      const [Wool.red, Color(0xFFCB6470)],
      width: 5,
      shadow: true,
    );
    y.cord(smooth(const [Offset(0, -64), Offset(4, -80)]), Wool.trunk[2], 4);
    y.leaf(const Offset(4, -74), -0.6, 22, Wool.youngLeaf[0], fat: 0.4);
  } else {
    // 딸기 셋
    for (final x in const [-30.0, 0.0, 30.0]) {
      y.fill(
        smooth([
          Offset(x - 16, -40),
          Offset(x + 16, -40),
          Offset(x, -6),
        ], closed: true),
        const [Wool.red, Color(0xFFD45C68)],
        width: 4,
        shadow: true,
      );
      y.leaf(Offset(x, -42), -1.9, 12, Wool.youngLeaf[0], fat: 0.5);
      y.leaf(Offset(x, -42), -1.2, 12, Wool.youngLeaf[1], fat: 0.5);
    }
  }
}

void tumbler(Yarn y, [int variant = 0]) {
  final body = variant.isEven
      ? const [Color(0xFFB9C9D6), Color(0xFFA3B5C4), Color(0xFFCDDAE4)]
      : const [Color(0xFFE6B9B5), Color(0xFFD8A39F), Color(0xFFF0CDCA)];
  y.fill(
    box(-22, -104, 22, 0, 10),
    body,
    width: 5,
    angle: math.pi / 2,
    shadow: true,
  );
  y.fill(box(-24, -118, 24, -100, 6), const [
    Color(0xFF55575F),
    Color(0xFF43454C),
  ], width: 4);
  y.fill(box(-23, -64, 23, -46, 2), const [Wool.cream], width: 4); // 손잡이 띠
  y.cord(smooth(const [Offset(-10, -92), Offset(-10, -72)]), Wool.white, 3);
}

/// 벽시계. 실외에서는 기둥 위에 올린다([pole]).
void clock(Yarn y, {bool pole = false}) {
  if (pole) {
    y.cord(smooth(const [Offset(0, 0), Offset(0, -260)]), Wool.ink, 9);
    y.fill(box(-24, -10, 24, 0, 3), const [Wool.ink], width: 5);
  }
  final c = pole ? const Offset(0, -300) : const Offset(0, -46);
  y.fill(ring(c, 46), Wool.trunk, width: 6, shadow: true);
  y.fill(ring(c, 36), const [Wool.white, Wool.cream], width: 5);
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    y.knot(c + Offset(math.cos(a) * 29, math.sin(a) * 29), 2, Wool.ink);
  }
  y.cord(smooth([c, c + const Offset(0, -24)]), Wool.ink, 4);
  y.cord(smooth([c, c + const Offset(16, 6)]), Wool.ink, 4);
  y.knot(c, 4, Wool.red);
}

/// 화분.
void plant(Yarn y) {
  for (var i = 0; i < 7; i++) {
    y.leaf(
      const Offset(0, -60),
      -math.pi / 2 + (i - 3) * 0.38,
      70 + (i.isEven ? 16 : 0),
      Wool.leaves[i % 4],
      fat: 0.32,
    );
  }
  y.fill(
    polygon(const [
      Offset(-40, -64),
      Offset(40, -64),
      Offset(30, 0),
      Offset(-30, 0),
    ]),
    const [Color(0xFFC77A55), Color(0xFFB66A47), Color(0xFFD58D68)],
    width: 5,
    angle: math.pi / 2,
    shadow: true,
  );
}

/// 액자 속 작은 풍경.
void frame(Yarn y) {
  y.fill(box(-62, -110, 62, 0, 3), Wool.trunk, width: 6, shadow: true);
  y.fill(box(-48, -96, 48, -14, 2), Wool.sky, width: 5, angle: 0.05);
  y.fill(
    smooth(const [
      Offset(-48, -14),
      Offset(-48, -40),
      Offset(-10, -58),
      Offset(30, -40),
      Offset(48, -48),
      Offset(48, -14),
    ], closed: true),
    Wool.meadow,
    width: 5,
  );
  y.knot(const Offset(26, -76), 9, Wool.butter);
}

/// 세워 두는 조명. 실외에서는 가로등처럼 길다([street]).
void lamp(Yarn y, {bool street = false}) {
  final h = street ? 420.0 : 230.0;
  y.cord(
    smooth([const Offset(0, 0), Offset(0, -h)]),
    street ? Wool.ink : Wool.trunk[2],
    street ? 9 : 6,
  );
  y.fill(box(-28, -10, 28, 0, 4), [
    street ? Wool.ink : Wool.trunk[2],
  ], width: 5);
  y.fill(
    polygon([
      Offset(-44, -h + 4),
      Offset(-26, -h - 52),
      Offset(26, -h - 52),
      Offset(44, -h + 4),
    ]),
    street
        ? const [Color(0xFF3E3A44), Color(0xFF2F2C35)]
        : const [Wool.cream, Wool.butter],
    width: 5,
    shadow: true,
  );
  y.knot(Offset(0, -h + 10), 10, Wool.moon[0]);
}
