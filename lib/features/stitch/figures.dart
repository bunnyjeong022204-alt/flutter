import 'dart:math' as math;
import 'dart:ui';

import 'objects.dart' show box;
import 'palette.dart';
import 'yarn.dart';

/// 사람과 동물. 원점은 발밑 가운데이고 위쪽이 음수다.

Path _oval(double x, double y, double rx, double ry) => Path()
  ..addOval(
    Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
  );

/// 기본 옷: 요즘 한국의 일상복 느낌(베이지·네이비·아이보리 니트·그레이·카키·더스티 핑크·카멜).
/// 2026-12-07 사용자 요청: 인물은 한국인 느낌을 기본으로 한다.
const _coats = [
  [Color(0xFFD9C7AA), Color(0xFFC6B293), Color(0xFFE6D7BE)],
  [Color(0xFF3F4D6B), Color(0xFF323E59), Color(0xFF55637F)],
  [Color(0xFFEFE6D6), Color(0xFFDDD1BD), Color(0xFFF8F2E6)],
  [Color(0xFF9C9EA6), Color(0xFF85878F), Color(0xFFB3B5BC)],
  [Color(0xFF8C9474), Color(0xFF767E60), Color(0xFFA3AA8A)],
  [Color(0xFFD7A9A8), Color(0xFFC59291), Color(0xFFE5BFBD)],
  [Color(0xFFB98A5E), Color(0xFFA2754C), Color(0xFFCB9F75)],
];

/// 기본 머리색: 검은색과 짙은 갈색(한국인 느낌).
const _hairs = [
  [Color(0xFF241C1E), Color(0xFF171214), Color(0xFF392D2F)],
  [Color(0xFF2E2424), Color(0xFF1F1818), Color(0xFF443636)],
  [Color(0xFF3D2A23), Color(0xFF2C1E19), Color(0xFF523A30)],
  [Color(0xFF47302A), Color(0xFF35231E), Color(0xFF5C4038)],
];

/// 기본 바지: 청바지, 검정 슬랙스, 베이지 면바지, 짙은 회색.
const _trousers = [
  [Color(0xFF51678A), Color(0xFF415476), Color(0xFF657C9E)],
  [Color(0xFF34303A), Color(0xFF26232B), Color(0xFF48434F)],
  [Color(0xFFC3B092), Color(0xFFAE9B7D), Color(0xFFD3C3A8)],
  [Color(0xFF5E5A6E), Color(0xFF4C4859), Color(0xFF706B82)],
];

/// 자유 요청의 색 이름(backend/wish_rules.py 의 COLORS)을 실 색 세 가닥으로.
const _named = {
  'black': [Color(0xFF241C1E), Color(0xFF171214), Color(0xFF392D2F)],
  'navy': [Color(0xFF34405C), Color(0xFF28324A), Color(0xFF4A5675)],
  'brown': [Color(0xFF7A4E33), Color(0xFF633E28), Color(0xFF93633F)],
  'beige': [Color(0xFFDCCBAE), Color(0xFFC9B797), Color(0xFFEADDC6)],
  'blonde': [Color(0xFFE0B86A), Color(0xFFCCA052), Color(0xFFEDCB8A)],
  'red': [Color(0xFFC0464F), Color(0xFFA5363F), Color(0xFFD5636B)],
  'pink': [Color(0xFFE59AB0), Color(0xFFD5829A), Color(0xFFF0B5C6)],
  'white': [Color(0xFFF4F0E8), Color(0xFFE2DDD2), Color(0xFFFBF9F4)],
  'grey': [Color(0xFFA7A7AD), Color(0xFF8F8F96), Color(0xFFBEBEC3)],
  'blue': [Color(0xFF6F93C6), Color(0xFF5A7DB0), Color(0xFF8AA9D6)],
  'green': [Color(0xFF7E9A68), Color(0xFF688455), Color(0xFF98B282)],
  'purple': [Color(0xFF9B7BB7), Color(0xFF8565A1), Color(0xFFB194C9)],
};

/// 기본 머리색들. 색 조합으로 그림을 물들일 때도 머리는 원래 색으로 둔다.
List<List<Color>> get hairShades => _hairs;

/// 색 이름의 실 색. 모르는 이름이면 null.
List<Color>? namedColors(String? name) => _named[name];

/// 뒤에서 본 사람. 옷자락과 머리카락이 실의 결을 따라 흐른다.
void person(Yarn y, int variant) {
  final coat = _coats[variant % _coats.length];
  final hair = _hairs[(variant ~/ 5) % _hairs.length];
  final hat = (variant ~/ 20).isEven;
  final long = (variant ~/ 40).isEven;

  // 발
  y.coil(
    const Offset(-17, -6),
    12,
    [Wool.ink, Wool.trunk[3]],
    width: 5,
    squash: 0.6,
  );
  y.coil(
    const Offset(18, -5),
    12,
    [Wool.ink, Wool.trunk[3]],
    width: 5,
    squash: 0.6,
  );
  // 팔
  for (final side in const [-1.0, 1.0]) {
    y.ribbon(
      smooth([
        Offset(22 * side, -138),
        Offset(44 * side, -104),
        Offset(52 * side, -66),
      ]),
      (t) => 11 - t * 3,
      [coat[1], coat[0]],
      width: 6,
    );
    y.knot(Offset(53 * side, -60), 7, Wool.skin);
  }
  final body = smooth(const [
    Offset(-24, -148),
    Offset(0, -156),
    Offset(24, -148),
    Offset(35, -100),
    Offset(60, -14),
    Offset(30, -8),
    Offset(0, -13),
    Offset(-30, -7),
    Offset(-61, -15),
    Offset(-36, -100),
  ], closed: true);
  y.fill(
    body,
    coat,
    width: 7,
    angle: math.pi / 2,
    wave: 5,
    waveLength: 150,
    shadow: true,
    edge: coat[1],
  );
  // 옷단
  y.cord(
    smooth(const [
      Offset(-56, -20),
      Offset(-20, -14),
      Offset(18, -19),
      Offset(56, -19),
    ]),
    Wool.cream,
    5,
  );

  y.coil(const Offset(0, -176), 27, [hair[0], hair[1], hair[2]], width: 6.5);
  for (var i = 0; i < (long ? 11 : 7); i++) {
    final x = -24 + i * (long ? 4.8 : 8.0) + y.jitter(3);
    final end = long ? y.between(-108, -86) : y.between(-150, -140);
    y.cord(
      smooth([
        Offset(x * 0.8, -180),
        Offset(x - 7, -160),
        Offset(x + 6, (end - 152) / 2),
        Offset(x - 4 + y.jitter(8), end),
      ]),
      hair[i % hair.length],
      5.5,
    );
  }
  if (hat) {
    y.coil(
      const Offset(0, -196),
      36,
      [Wool.cream, Wool.cloud[1]],
      width: 6,
      squash: 0.36,
    );
    y.coil(
      const Offset(0, -206),
      20,
      [Wool.cloud[2], Wool.cream],
      width: 5.5,
      squash: 0.72,
    );
    y.cord(
      smooth(const [Offset(-18, -201), Offset(0, -196), Offset(19, -202)]),
      coat[1],
      5,
    );
  }
  // 바람에 날리는 목도리
  final scarf = y.pick(const [
    Wool.cream,
    Wool.butter,
    Wool.rose,
    Wool.cornflower,
  ]);
  y.ribbon(
    smooth(const [
      Offset(-20, -146),
      Offset(8, -138),
      Offset(34, -142),
      Offset(62, -128),
      Offset(78, -136),
    ]),
    (t) => 6 - t * 3,
    [scarf, darken(scarf, 0.12)],
    width: 5,
  );
}

void _eye(Yarn y, double x, double v, [double r = 3.6]) {
  y.knot(Offset(x, v), r, Wool.ink);
}

void rabbit(Yarn y, int variant) {
  final fur = variant.isEven
      ? const [Color(0xFFB08A6C), Color(0xFF997459), Color(0xFFC5A487)]
      : const [Color(0xFFEDE3D2), Color(0xFFDCCDB8), Color(0xFFF8F1E4)];
  for (final ear in const [(-30.0, -1.95), (-16.0, -1.35)]) {
    y.leaf(Offset(ear.$1, -62), ear.$2, 40, fur[0], fat: 0.24);
    y.cord(
      smooth([Offset(ear.$1, -66), Offset(ear.$1, -66) + polar(ear.$2, 26)]),
      Wool.blush,
      4,
    );
  }
  y.fill(
    _oval(10, -27, 33, 27),
    fur,
    width: 5.5,
    angle: -0.5,
    wave: 3,
    bend: 18,
    shadow: true,
  );
  y.coil(const Offset(20, -20), 18, [fur[1], fur[0]], width: 5);
  y.fill(
    _oval(-23, -52, 21, 19),
    fur,
    width: 5,
    angle: 0.5,
    wave: 2,
    shadow: true,
  );
  y.coil(const Offset(43, -22), 10, const [Wool.white, Wool.cream], width: 4);
  y.cord(smooth(const [Offset(-16, -8), Offset(-30, -3)]), fur[2], 8);
  y.cord(smooth(const [Offset(14, -3), Offset(32, -3)]), fur[2], 8);
  _eye(y, -30, -56);
  y.knot(const Offset(-43, -48), 3.4, Wool.berry);
}

void deer(Yarn y, int variant) {
  const coat = [Color(0xFFBC7749), Color(0xFFA5633B), Color(0xFFCD905F)];
  for (final leg in const [
    (-30.0, -34.0),
    (-10.0, -4.0),
    (40.0, 34.0),
    (56.0, 62.0),
  ]) {
    y.ribbon(
      smooth([
        Offset(leg.$1, -58),
        Offset((leg.$1 + leg.$2) / 2, -30),
        Offset(leg.$2, -3),
      ]),
      (t) => 7 - t * 3.5,
      coat,
      width: 5,
    );
    y.knot(Offset(leg.$2, -3), 5, Wool.ink);
  }
  y.ribbon(
    smooth(const [Offset(-24, -70), Offset(-46, -102), Offset(-52, -122)]),
    (t) => 17 - t * 6,
    coat,
    width: 5.5,
  );
  y.fill(
    _oval(16, -67, 57, 30),
    coat,
    width: 6,
    angle: -0.12,
    wave: 4,
    bend: 14,
    shadow: true,
  );
  y.cord(
    smooth(const [Offset(-30, -52), Offset(8, -42), Offset(46, -50)]),
    Wool.cream,
    7,
  );
  y.coil(const Offset(70, -80), 12, const [Wool.cream, Wool.white], width: 4.5);
  y.leaf(const Offset(-40, -134), -0.62, 34, coat[2], fat: 0.28);
  y.leaf(const Offset(-66, -134), -2.35, 34, coat[0], fat: 0.28);
  y.fill(_oval(-56, -124, 22, 19), coat, width: 5, angle: 0.7, shadow: true);
  y.coil(const Offset(-72, -114), 11, [Wool.cream, Wool.path[0]], width: 4);
  _eye(y, -57, -128, 4.2);
  y.knot(const Offset(-81, -115), 4.4, Wool.ink);
  for (var i = 0; i < 12; i++) {
    y.knot(
      Offset(y.between(-6, 56), y.between(-86, -64)),
      y.between(2.4, 3.8),
      Wool.cream,
    );
  }
}

void cat(Yarn y, int variant) {
  final fur = const [
    [Color(0xFFD99352), Color(0xFFC17A3C), Color(0xFFE8AD72)],
    [Color(0xFF8E8A8C), Color(0xFF757074), Color(0xFFABA6A6)],
    [Color(0xFFF0E7D8), Color(0xFFD8CBB8), Color(0xFFFAF4E8)],
  ][variant % 3];
  y.ribbon(
    smooth(const [
      Offset(22, -12),
      Offset(58, -10),
      Offset(62, -44),
      Offset(46, -62),
    ]),
    (t) => 8 - t * 3,
    fur,
    width: 5,
  );
  final body = smooth(const [
    Offset(-24, -54),
    Offset(0, -66),
    Offset(24, -52),
    Offset(36, -6),
    Offset(0, -1),
    Offset(-34, -6),
  ], closed: true);
  y.fill(
    body,
    fur,
    width: 6,
    angle: math.pi / 2,
    wave: 3,
    bend: 12,
    shadow: true,
  );
  for (final side in const [-1.0, 1.0]) {
    y.fill(
      polygon([
        Offset(8 * side, -96),
        Offset(28 * side, -112),
        Offset(29 * side, -80),
      ]),
      fur,
      width: 4.5,
      angle: 1.2 * side,
      edge: fur[1],
    );
  }
  y.coil(const Offset(0, -76), 30, fur, width: 5.5, squash: 0.88);
  y.coil(
    const Offset(0, -66),
    11,
    const [Wool.white, Wool.cream],
    width: 4,
    squash: 0.7,
  );
  _eye(y, -12, -79);
  _eye(y, 12, -79);
  y.knot(const Offset(0, -69), 3.2, Wool.berry);
  for (final side in const [-1.0, 1.0]) {
    y.cord(
      smooth([Offset(7 * side, -66), Offset(36 * side, -70)]),
      Wool.cream,
      1.8,
    );
    y.cord(
      smooth([Offset(7 * side, -63), Offset(34 * side, -59)]),
      Wool.cream,
      1.8,
    );
    y.coil(
      Offset(13 * side, -6),
      11,
      [fur[2], fur[0]],
      width: 4.5,
      squash: 0.7,
    );
  }
}

void dog(Yarn y, int variant) {
  final fur = variant.isEven
      ? const [Color(0xFFD7B083), Color(0xFFC19667), Color(0xFFE6C9A2)]
      : const [Color(0xFFF1E8DA), Color(0xFFD9CAB5), Color(0xFFFAF5EA)];
  const ears = [Color(0xFF8C5F42), Color(0xFF764D35)];
  y.ribbon(
    smooth(const [Offset(30, -26), Offset(56, -40), Offset(62, -66)]),
    (t) => 7 - t * 3,
    fur,
    width: 5,
  );
  final body = smooth(const [
    Offset(-28, -58),
    Offset(4, -66),
    Offset(34, -46),
    Offset(42, -6),
    Offset(0, -1),
    Offset(-36, -6),
  ], closed: true);
  y.fill(body, fur, width: 6, angle: 1.3, wave: 3, bend: 14, shadow: true);
  y.coil(const Offset(18, -24), 20, [fur[1], fur[0]], width: 5.5);
  y.coil(const Offset(-14, -82), 31, fur, width: 5.5, squash: 0.92);
  for (final side in const [-1.0, 1.0]) {
    y.leaf(
      Offset(-14 + 23 * side, -102),
      math.pi / 2 - 0.35 * side,
      46,
      ears[0],
      fat: 0.3,
    );
  }
  y.coil(
    const Offset(-18, -68),
    15,
    const [Wool.cream, Wool.white],
    width: 4.5,
    squash: 0.74,
  );
  _eye(y, -26, -86);
  _eye(y, -3, -86);
  y.knot(const Offset(-19, -74), 5.5, Wool.ink);
  y.cord(
    smooth(const [Offset(-27, -60), Offset(-18, -55), Offset(-9, -60)]),
    Wool.red,
    3,
  );
  y.cord(smooth(const [Offset(-22, -5), Offset(-34, -3)]), fur[2], 9);
  y.cord(smooth(const [Offset(4, -4), Offset(-8, -3)]), fur[2], 9);
}

/// [variant] 가 홀수면 날고, 짝수면 앉아 있다.
void bluebird(Yarn y, int variant) {
  const blue = [Color(0xFF6D8FC4), Color(0xFF55759F), Color(0xFF93AEDA)];
  final flying = variant.isOdd;
  y.leaf(const Offset(12, -14), flying ? 0.35 : 0.55, 32, blue[1], fat: 0.22);
  if (flying) y.leaf(const Offset(0, -24), -1.95, 40, blue[1], fat: 0.28);
  y.fill(
    _oval(0, -17, 20, 14),
    blue,
    width: 4.2,
    angle: -0.35,
    bend: 8,
    shadow: true,
  );
  y.coil(
    const Offset(-8, -13),
    10,
    const [Wool.peach, Wool.cream],
    width: 3.6,
    squash: 0.85,
  );
  y.coil(const Offset(-15, -28), 11, blue, width: 3.8);
  y.leaf(
    const Offset(2, -20),
    flying ? -1.25 : 0.3,
    flying ? 42 : 24,
    blue[2],
    fat: 0.28,
  );
  _eye(y, -18, -30, 2.4);
  y.fill(
    polygon(const [Offset(-25, -30), Offset(-36, -26), Offset(-24, -23)]),
    const [Wool.butter],
    width: 2.6,
  );
  if (!flying) {
    y.cord(smooth(const [Offset(-5, -5), Offset(-6, 0)]), Wool.door, 2.6);
    y.cord(smooth(const [Offset(5, -5), Offset(5, 0)]), Wool.door, 2.6);
  }
}

/// 앞에서 본 사람. 얼굴의 눈과 입으로 [expression](calm·smile·sad·surprised·sleepy·angry)을 보인다.
/// [dance] 면 두 팔을 머리 위로 벌린다. [coatColors] 가 있으면 그 색 웃옷을 입는다(참고 사진·자유 요청의 색).
/// [hairColors]·[longHair] 는 자유 요청의 머리색·길이(성별)다. 없으면 기본 머리다.
/// [sitting] 이면 무릎을 굽혀 앉고, [reach] 면 한 손을 들어 손잡이를 잡는다.
/// [turn] 은 얼굴이 향하는 쪽(-1 왼쪽, 0 정면, 1 오른쪽)이다. 서로 바라볼 때 쓴다.
void personFront(
  Yarn y,
  int variant, {
  String expression = 'calm',
  bool sitting = false,
  bool squat = false,
  bool reach = false,
  bool dance = false,
  double turn = 0,
  List<Color>? coatColors,
  List<Color>? hairColors,
  bool? longHair,
}) {
  final coat = coatColors ?? _coats[variant % _coats.length];
  final hair = hairColors ?? _hairs[(variant ~/ 5) % _hairs.length];
  final long = longHair ?? (variant ~/ 40).isEven;
  final trousers = _trousers[(variant ~/ 7) % _trousers.length];

  // 다리와 신발
  if (squat) {
    // 쪼그려 앉으면 발을 벌리고 정강이가 짧게 보인다. 무릎은 웃옷 위에 따로 놓는다.
    for (final side in const [-1.0, 1.0]) {
      y.ribbon(
        smooth([Offset(26 * side, -46), Offset(24 * side, -10)]),
        (t) => 10,
        trousers,
        width: 6,
      );
      y.coil(
        Offset(26 * side, -6),
        12,
        [Wool.ink, Wool.trunk[3]],
        width: 5,
        squash: 0.6,
      );
    }
  } else if (sitting) {
    for (final side in const [-1.0, 1.0]) {
      // 아래로 내린 정강이. 무릎은 웃옷 위에 따로 놓는다.
      y.ribbon(
        smooth([Offset(17 * side, -50), Offset(17 * side, -10)]),
        (t) => 9,
        trousers,
        width: 6,
      );
      y.coil(
        Offset(18 * side, -6),
        11,
        [Wool.ink, Wool.trunk[3]],
        width: 5,
        squash: 0.6,
      );
    }
  } else {
    for (final side in const [-1.0, 1.0]) {
      y.ribbon(
        smooth([Offset(12 * side, -72), Offset(14 * side, -10)]),
        (t) => 10,
        trousers,
        width: 6,
      );
      y.coil(
        Offset(15 * side, -6),
        12,
        [Wool.ink, Wool.trunk[3]],
        width: 5,
        squash: 0.6,
      );
    }
  }

  void upper() {
    // 뒤로 늘어진 긴 머리
    if (long) {
      y.fill(
        smooth(const [
          Offset(-28, -186),
          Offset(-34, -150),
          Offset(-30, -122),
          Offset(30, -122),
          Offset(34, -150),
          Offset(28, -186),
        ], closed: true),
        hair,
        width: 5.5,
        angle: math.pi / 2,
        wave: 3,
      );
    }
    // 팔
    for (final side in const [-1.0, 1.0]) {
      final up = reach && side > 0;
      if (dance) {
        // 춤추는 팔: 양팔을 머리 위로 비스듬히 뻗는다.
        y.ribbon(
          smooth([
            Offset(22 * side, -144),
            Offset(48 * side, -186),
            Offset(64 * side, -232),
          ]),
          (t) => 10 - t * 2,
          [coat[1], coat[0]],
          width: 6,
        );
        y.knot(Offset(66 * side, -240), 7, Wool.skin);
        continue;
      }
      y.ribbon(
        smooth(
          up
              ? [Offset(22 * side, -144), Offset(34, -190), Offset(40, -244)]
              : [
                  Offset(22 * side, -144),
                  Offset(36 * side, -112),
                  Offset(38 * side, -82),
                ],
        ),
        (t) => 10 - t * 2,
        [coat[1], coat[0]],
        width: 6,
      );
      y.knot(
        up ? const Offset(40, -250) : Offset(38 * side, -76),
        7,
        Wool.skin,
      );
    }
    // 웃옷
    y.fill(
      smooth(const [
        Offset(-24, -150),
        Offset(0, -156),
        Offset(24, -150),
        Offset(32, -110),
        Offset(38, -64),
        Offset(0, -60),
        Offset(-38, -64),
        Offset(-32, -110),
      ], closed: true),
      coat,
      width: 7,
      angle: math.pi / 2,
      wave: 4,
      shadow: true,
      edge: coat[1],
    );
    // 단추 줄
    for (var v = -138.0; v < -70; v += 22) {
      y.knot(Offset(0, v), 3, darken(coat[1], 0.2));
    }
    // 목과 얼굴
    y.knot(const Offset(0, -156), 8, Wool.skin);
    final face = Offset(turn * 4, -180);
    y.fill(
      _oval(face.dx, face.dy, 23, 25),
      [Wool.skin, lighten(Wool.skin, 0.1), darken(Wool.skin, 0.04)],
      width: 5,
      angle: math.pi / 2,
      edge: darken(Wool.skin, 0.12),
    );
    // 앞머리
    y.fill(
      smooth([
        face + const Offset(-25, 4),
        face + const Offset(-24, -16),
        face + const Offset(0, -30),
        face + const Offset(24, -16),
        face + const Offset(25, 4),
        face + const Offset(16, -10),
        face + const Offset(0, -13),
        face + const Offset(-16, -10),
      ], closed: true),
      hair,
      width: 5,
      angle: 0.3,
    );
    _face(y, face + Offset(turn * 5, 0), expression);
  }

  if (squat) {
    // 몸이 많이 내려오고, 양 무릎이 웃옷 자락 앞으로 올라온다. 손은 무릎 위에 놓인다.
    y.place(const Offset(0, 50), 1, upper);
    for (final side in const [-1.0, 1.0]) {
      y.fill(
        _oval(22 * side, -38, 15, 13),
        trousers,
        width: 5.5,
        angle: math.pi / 2,
        shadow: true,
        edge: trousers[1],
      );
      // 무릎 위에 얹은 손
      y.knot(Offset(30 * side, -42), 7, Wool.skin);
    }
  } else if (sitting) {
    // 앉으면 몸이 내려오고, 앞으로 나온 무릎이 웃옷 자락을 덮는다.
    y.place(const Offset(0, 22), 1, upper);
    y.fill(
      box(-32, -64, 32, -40, 10),
      trousers,
      width: 5.5,
      shadow: true,
      edge: trousers[1],
    );
  } else {
    upper();
  }
}

/// 엎드려 누운 사람(옆에서 본 모습). 원점은 바닥(침대·돗자리) 위 몸 가운데이고,
/// 머리는 왼쪽에서 두 팔꿈치로 턱을 괴고, 다리는 오른쪽으로 뻗고 한쪽 발을 들어 올린다.
void personProne(
  Yarn y,
  int variant, {
  String expression = 'calm',
  List<Color>? coatColors,
  List<Color>? hairColors,
  bool? longHair,
}) {
  final coat = coatColors ?? _coats[variant % _coats.length];
  final hair = hairColors ?? _hairs[(variant ~/ 5) % _hairs.length];
  final long = longHair ?? (variant ~/ 40).isEven;
  final trousers = _trousers[(variant ~/ 7) % _trousers.length];

  // 다리: 하나는 뻗고, 하나는 무릎을 굽혀 발을 든다.
  y.ribbon(
    smooth(const [Offset(36, -24), Offset(100, -22), Offset(128, -62)]),
    (t) => 10,
    trousers,
    width: 6,
  );
  y.knot(const Offset(130, -70), 9, Wool.skin);
  y.ribbon(
    smooth(const [Offset(36, -12), Offset(100, -10), Offset(150, -10)]),
    (t) => 11,
    trousers,
    width: 6,
  );
  y.knot(const Offset(158, -12), 9, Wool.skin);
  // 몸통(웃옷)
  y.fill(
    smooth(const [
      Offset(-58, -38),
      Offset(-10, -44),
      Offset(40, -34),
      Offset(48, -10),
      Offset(0, -3),
      Offset(-58, -6),
    ], closed: true),
    coat,
    width: 7,
    angle: 0.1,
    wave: 4,
    shadow: true,
    edge: coat[1],
  );
  // 뒤로 늘어진 긴 머리(얼굴 뒤)
  const face = Offset(-88, -92);
  if (long) {
    y.fill(
      smooth([
        face + const Offset(-22, -22),
        face + const Offset(26, -26),
        face + const Offset(40, 6),
        face + const Offset(34, 34),
        face + const Offset(14, 22),
      ], closed: true),
      hair,
      width: 5.5,
      angle: math.pi / 2,
      wave: 3,
    );
  }
  // 목과 얼굴
  y.knot(const Offset(-76, -64), 8, Wool.skin);
  y.fill(
    _oval(face.dx, face.dy, 23, 25),
    [Wool.skin, lighten(Wool.skin, 0.1), darken(Wool.skin, 0.04)],
    width: 5,
    angle: math.pi / 2,
    edge: darken(Wool.skin, 0.12),
  );
  y.fill(
    smooth([
      face + const Offset(-25, 4),
      face + const Offset(-24, -16),
      face + const Offset(0, -30),
      face + const Offset(24, -16),
      face + const Offset(25, 4),
      face + const Offset(16, -10),
      face + const Offset(0, -13),
      face + const Offset(-16, -10),
    ], closed: true),
    hair,
    width: 5,
    angle: 0.3,
  );
  _face(y, face, expression);
  // 팔: 팔꿈치를 바닥에 대고 손으로 턱을 괸다.
  for (final dx in const [0.0, 14.0]) {
    y.ribbon(
      smooth([
        Offset(-40 + dx, -32),
        Offset(-62 + dx, -8),
        Offset(-92 + dx * 0.6, -56),
      ]),
      (t) => 10 - t * 2,
      [coat[1], coat[0]],
      width: 6,
    );
  }
  for (final dx in const [-12.0, 8.0]) {
    y.knot(Offset(-88 + dx, -62), 7, Wool.skin);
  }
}

/// 눈·눈썹·입·볼. 원점은 얼굴 가운데.
void _face(Yarn y, Offset c, String expression) {
  final mouth = Wool.berry;
  for (final side in const [-1.0, 1.0]) {
    final eye = c + Offset(9 * side, 0);
    switch (expression) {
      case 'smile':
        // 웃어서 감긴 눈
        y.cord(
          smooth([
            eye + const Offset(-4, 1),
            eye + const Offset(0, -3),
            eye + const Offset(4, 1),
          ]),
          Wool.ink,
          2.4,
        );
      case 'surprised':
        y.knot(eye, 4.2, Wool.ink);
        y.cord(
          smooth([eye + Offset(-4 * side, -10), eye + Offset(4 * side, -11)]),
          Wool.ink,
          2,
        );
      case 'sad':
        y.knot(eye + const Offset(0, 1), 3.2, Wool.ink);
        // 안쪽이 올라간 눈썹
        y.cord(
          smooth([eye + Offset(5 * side, -8), eye + Offset(-4 * side, -11)]),
          Wool.ink,
          2,
        );
      case 'sleepy':
        // 스르르 감긴 눈
        y.cord(
          smooth([
            eye + const Offset(-4, -1),
            eye + const Offset(0, 2),
            eye + const Offset(4, -1),
          ]),
          Wool.ink,
          2.4,
        );
      case 'angry':
        y.knot(eye + const Offset(0, 1), 3.4, Wool.ink);
        // 안쪽이 내려간 눈썹
        y.cord(
          smooth([eye + Offset(-6 * side, -12), eye + Offset(4 * side, -7)]),
          Wool.ink,
          2.4,
        );
      default:
        y.knot(eye, 3.4, Wool.ink);
    }
    y.knot(c + Offset(14 * side, 9), 4, Wool.blush);
  }
  switch (expression) {
    case 'smile':
      y.cord(
        smooth([
          c + const Offset(-8, 11),
          c + const Offset(0, 16),
          c + const Offset(8, 11),
        ]),
        mouth,
        2.6,
      );
    case 'surprised':
      y.coil(c + const Offset(0, 14), 4.5, [
        mouth,
        darken(mouth, 0.2),
      ], width: 2.4);
    case 'sad':
      y.cord(
        smooth([
          c + const Offset(-7, 16),
          c + const Offset(0, 12),
          c + const Offset(7, 16),
        ]),
        mouth,
        2.4,
      );
    case 'sleepy':
      y.coil(c + const Offset(0, 14), 2.8, [
        mouth,
        darken(mouth, 0.2),
      ], width: 2);
    case 'angry':
      y.cord(
        smooth([
          c + const Offset(-7, 15),
          c + const Offset(0, 13),
          c + const Offset(7, 15),
        ]),
        mouth,
        2.6,
      );
    default:
      // 차분한 얼굴도 굳은 무표정이 아니라 입꼬리가 살짝 올라간 얼굴.
      y.cord(
        smooth([
          c + const Offset(-6, 12),
          c + const Offset(0, 14),
          c + const Offset(6, 12),
        ]),
        mouth,
        2.4,
      );
  }
}
