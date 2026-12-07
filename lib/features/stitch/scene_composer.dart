import 'dart:math' as math;
import 'dart:ui';

import '../../models/story.dart';
import 'figures.dart';
import 'objects.dart';
import 'palette.dart';
import 'yarn.dart';

/// 펼친 두 쪽 크기. 가운데([gutter])가 책이 접히는 곳이다.
const sceneSize = Size(1200, 800);
const gutter = 600.0;

/// 오른쪽 쪽 아래, 글이 놓이는 자리. 인물은 이 위에 선다.
const textArea = Rect.fromLTRB(650, 640, 1160, 780);

/// 장면을 두 쪽에 걸친 털실 그림으로 놓는다. 같은 장면과 [seed] 는 같은 그림이다.
/// 돌려주는 순서가 수놓는 순서다(먼 하늘에서 앞쪽 꽃까지).
///
/// [silhouette] 면 하늘·언덕·바다 같은 바탕은 빼고 성, 나무, 인물, 동물처럼
/// 모양이 있는 것만 놓는다. 자수 도안을 만들 때 쓴다.
List<Stitch> composeScene(
  SceneSpec scene,
  int seed, {
  bool silhouette = false,
}) => _Scene(scene, _yarn(scene, seed), silhouette).compose();

/// 색 조합을 골랐으면 그림과 자수 도안의 실 전체를 그 색 중심으로 놓는다(2026-12-07 사용자 요청).
/// 피부·눈·머리, 그리고 자유 요청에서 직접 말한 머리·옷 색만 예외로 원래 색을 쓴다.
Yarn _yarn(SceneSpec scene, int seed) {
  final yarn = Yarn(seed);
  final colors = scene.paletteColors;
  if (colors == null) return yarn;
  return yarn
    ..tone = paletteTone(
      [for (final c in colors) Color(c)],
      [
        Wool.skin,
        Wool.ink,
        for (final shades in hairShades) ...shades,
        ...?namedColors(scene.hair),
        ...?namedColors(scene.outfit),
      ],
    );
}

class _Scene {
  _Scene(this.scene, this.y, this.silhouette)
    : objects = scene.objects,
      people = math.min(4, scene.objects.where((o) => o == 'person').length);

  final SceneSpec scene;
  final Yarn y;
  final bool silhouette;
  final List<String> objects;
  final int people;

  /// 해나 달의 가로 위치. 구름이 가리지 않게 한다.
  double? _orbX;

  static const _ground = 585.0;
  static const _animals = {'cat', 'dog', 'rabbit', 'deer'};

  /// 자유 요청의 머리색·옷 색(2026-12-07). 없으면 null 이라 한국인 느낌의 기본값을 쓴다.
  List<Color>? get _hairColors => namedColors(scene.hair);
  List<Color>? get _outfit => namedColors(scene.outfit);

  /// [i] 번째 사람의 머리 길이. 요청한 길이, 그다음 성별(여자는 긴 머리, 남자는 짧은 머리).
  bool? _longHair(int i) => switch (scene.hairLength) {
    'long' => true,
    'short' => false,
    _ => i < scene.genders.length ? scene.genders[i] == 'f' : null,
  };

  /// 손에 들 것. 자유 요청에서 들어 달라고 한 것이 먼저다.
  List<String> _handItems(int max) {
    final held = [
      for (final h in scene.held)
        if (handItems.contains(h) || h == 'flower') h,
    ];
    return [
      ...held,
      for (final o in objects)
        if (handItems.contains(o) && !held.contains(o)) o,
    ].take(max).toList();
  }

  String get weather => scene.weather;
  bool get night => weather == 'night';
  bool get grey => const {'cloud', 'rain', 'snow'}.contains(weather);
  bool get sea => scene.background == 'sea';
  bool has(String name) => objects.contains(name);

  /// 다시 그리기에서 '몽환적'을 고른 그림. 소용돌이 하늘, 언덕과 오솔길, 큰 나무, 장미 덤불,
  /// 성 같은 동화풍 연출은 이때만 쓴다. 장소·인물·사건은 같다.
  bool get dreamy => scene.dreamy;

  /// 버스·지하철 안. 언덕 풍경 대신 실내를 그린다.
  bool get vehicle => const {'bus', 'subway'}.contains(scene.background);

  /// 풀밭과 나무가 있는 곳(공원). 그 밖의 현실 장면은 도시의 포장된 바닥이다.
  bool get green => scene.background == 'park';

  /// 방·연습실·카페·교실·식당 안. 하늘과 거리 대신 벽과 바닥을 그린다.
  bool get interior => const {
    'room',
    'studio',
    'cafe',
    'school',
    'restaurant',
  }.contains(scene.background);

  /// 장소를 말하지 않은 장면. 지어낸 건물 없이 하늘과 땅만 둔다.
  bool get plain => scene.background == 'plain' && !dreamy;

  String get pose => scene.pose;

  /// 참고 사진의 대표 색. 주인공의 옷과 실내 벽에 입힌다.
  Color? get tint => scene.tint == null ? null : Color(scene.tint!);

  /// 고른 색 조합(2026-12-07 사용자 요청). 옷과 실내 벽에 입힌다.
  List<Color>? get _palette =>
      scene.paletteColors?.map((c) => Color(c)).toList();

  /// 색 조합에서 [i] 번째 사람의 옷 색. 사람마다 다른 색이 되도록 건너뛰며 고른다.
  List<Color>? _paletteCoat(int i) {
    final colors = _palette;
    if (colors == null) return null;
    final c = colors[(i * 2 + 1) % colors.length];
    return [c, darken(c, 0.14), lighten(c, 0.14)];
  }

  /// 인물 발끝의 높이. 인물이 그림의 주인공으로 크게 서도록 아래쪽에 둔다.
  static const _feet = 748.0;

  List<Stitch> compose() {
    if (vehicle) {
      _vehicle();
      return y.stitches;
    }
    if (interior) {
      _interior();
    } else {
      _sky();
      _clouds();
      if (sea) {
        _sea();
      } else if (!silhouette && (dreamy || green)) {
        _farHills();
      }
      _landmark();
      if (!silhouette) _nearGround();
      if (!sea && (dreamy || green)) _path();
      if (dreamy || green) {
        _leftTrees();
        _bigTree();
      }
    }
    _middle();
    _figures();
    _foreground();
    _floating();
    if (!interior) _weatherFx();
    return y.stitches;
  }

  // ── 하늘 ──

  void _sky() {
    final colors = night
        ? Wool.nightSky
        : grey
        ? Wool.greySky
        : Wool.sky;
    final swirl = night
        ? Wool.nightSwirl
        : grey
        ? Wool.greySwirl
        : Wool.skySwirl;
    if (!silhouette) {
      y.fill(
        Path()..addRect(const Rect.fromLTWH(0, 0, 1200, 600)),
        colors,
        width: 10,
        angle: 0.06,
        // 몽환적이면 물결치는 하늘, 아니면 잔잔한 하늘
        wave: dreamy ? 18 : 3,
        waveLength: 280,
      );
      // 반 고흐의 하늘처럼 감긴 소용돌이. 몽환적일 때만.
      for (var i = 0; i < (dreamy ? 7 : 0); i++) {
        final at = Offset(80 + i * 170 + y.jitter(50), y.between(50, 260));
        y.coil(at, y.between(36, 70), [
          swirl[i % 3],
          colors[i % 4],
          swirl[(i + 1) % 3],
        ], width: 8);
      }
    }
    if (night) {
      _orb(Offset(y.between(500, 560), 110), 58, Wool.moon);
      for (var i = 0; i < 9; i++) {
        y.knot(
          Offset(y.between(40, 1160), y.between(30, 300)),
          y.between(3, 5.5),
          Wool.moon[0],
        );
      }
    } else if (!grey) {
      _orb(
        Offset(y.between(500, 560), 115),
        weather == 'sun' ? 84 : 66,
        Wool.sun,
      );
    }
  }

  void _orb(Offset at, double radius, List<Color> colors) {
    _orbX = at.dx;
    for (var r = radius + 30; r > radius + 6; r -= 9) {
      y.cord(ring(at, r), lighten(colors[0], 0.35).withValues(alpha: 0.8), 6);
    }
    y.coil(at, radius, colors, width: 9);
  }

  void _clouds() {
    final count = grey
        ? 4
        : night
        ? 1
        : 2;
    final colors = grey ? Wool.rainCloud : Wool.cloud;
    for (var i = 0; i < count; i++) {
      var x = 170 + (i + 0.5) * 900 / count + y.jitter(60);
      final orb = _orbX;
      if (orb != null && (x - orb).abs() < 180) {
        x = orb + (x < orb ? -240 : 240);
      }
      final at = Offset(x, y.between(80, 230));
      for (final part in const [
        (-56.0, 12.0, 36.0),
        (-12.0, -14.0, 48.0),
        (40.0, 4.0, 38.0),
        (80.0, 18.0, 26.0),
      ]) {
        y.coil(
          at + Offset(part.$1, part.$2),
          part.$3,
          colors,
          width: 9,
          squash: 0.82,
        );
      }
    }
  }

  // ── 땅 ──

  Path _below(
    double Function(double x) top, {
    double from = -20,
    double to = 1220,
  }) {
    final points = [for (var x = from; x <= to; x += 30) Offset(x, top(x))];
    return Path()
      ..moveTo(from, 820)
      ..addPolygon([Offset(from, 820), ...points, Offset(to, 820)], true);
  }

  void _farHills() {
    final phase = y.between(0, 6);
    double top(double x) =>
        452 + math.sin(x / 190 + phase) * 30 + math.sin(x / 71) * 8;
    y.contour(_below(top), top, Wool.meadow, width: 9, ripple: 4);
    for (var i = 0; i < 4; i++) {
      final x = 650 + i * 120 + y.jitter(30);
      y.coil(Offset(x, top(x) + 6), y.between(20, 30), [
        Wool.hill[i % 3],
        Wool.leaves[i % 4],
      ], width: 7);
    }
  }

  void _sea() {
    const waterTop = 430.0;
    if (!silhouette) {
      y.fill(
        Path()..addRect(const Rect.fromLTRB(0, waterTop, 1200, 640)),
        Wool.sea,
        width: 8,
        wave: 6,
        waveLength: 120,
      );
      for (var i = 0; i < 14; i++) {
        final x = y.between(30, 1150);
        final v = y.between(waterTop + 20, 600);
        y.cord(
          smooth([Offset(x, v), Offset(x + 16, v - 8), Offset(x + 32, v)]),
          Wool.foam,
          4,
        );
      }
      y.cord(
        smooth([
          for (var x = 0.0; x <= 1200; x += 40)
            Offset(x, waterTop + math.sin(x / 50) * 3),
        ]),
        Wool.foam,
        5,
      );
    }
    // 돛단배
    y.place(Offset(y.between(440, 520), 520), 1, () {
      y.fill(
        polygon(const [
          Offset(-52, -18),
          Offset(52, -18),
          Offset(36, 4),
          Offset(-36, 4),
        ]),
        Wool.trunk,
        width: 5,
      );
      y.fill(
        polygon(const [Offset(-2, -24), Offset(-2, -120), Offset(-48, -24)]),
        Wool.cloud,
        width: 4,
        angle: 1.4,
      );
      y.fill(
        polygon(const [Offset(4, -24), Offset(4, -100), Offset(40, -24)]),
        [Wool.blush, Wool.cream],
        width: 4,
        angle: 1.7,
      );
    });
  }

  void _nearGround() {
    final phase = y.between(0, 6);
    if (sea) {
      double top(double x) => 616 + math.sin(x / 210 + phase) * 16;
      y.contour(_below(top), top, Wool.sand, width: 9);
      return;
    }
    if (plain) {
      // 장소를 모를 때: 건물 없이 완만한 풀밭 하나.
      double ground(double x) => 560 + math.sin(x / 260 + phase) * 10;
      y.contour(_below(ground), ground, Wool.meadow, width: 9, ripple: 2);
      return;
    }
    if (!dreamy && !green) {
      // 도시의 포장된 바닥과 연석
      double floor(double x) => 548 + math.sin(x / 300 + phase) * 4;
      y.contour(_below(floor), floor, _pavement, width: 9, ripple: 1);
      y.cord(
        smooth([
          for (var x = 0.0; x <= 1200; x += 100) Offset(x, floor(x) + 3),
        ]),
        _pavement[2],
        6,
      );
      return;
    }
    // 왼쪽 쪽의 짙은 언덕과 오른쪽 쪽의 풀밭
    double left(double x) => 600 + math.sin(x / 120 + phase) * 26 - x * 0.05;
    y.contour(_below(left, to: gutter), left, Wool.hill, width: 9);
    double right(double x) => _ground - 18 + math.sin(x / 160 + phase) * 12;
    y.contour(
      _below(right, from: gutter),
      right,
      Wool.youngLeaf,
      width: 9,
      ripple: 2,
    );
    // 풀밭의 작은 꽃
    for (var i = 0; i < 9; i++) {
      y.knot(
        Offset(y.between(620, 1180), y.between(_ground - 4, 760)),
        y.between(3.5, 5.5),
        y.pick(const [Wool.white, Wool.butter, Wool.blush, Wool.lilac]),
      );
    }
  }

  void _path() {
    final spine = smooth(const [
      Offset(170, 820),
      Offset(300, 720),
      Offset(230, 620),
      Offset(330, 530),
      Offset(290, 470),
      Offset(320, 430),
    ]);
    y.ribbon(spine, (t) => 54 * (1 - t) + 7, Wool.path, width: 7);
  }

  // ── 왼쪽 쪽: 먼 곳의 풍경 ──

  void _landmark() {
    switch (scene.background) {
      case 'sea':
        _cliff(const Offset(170, 470), 140);
        y.place(const Offset(170, 476), 0.9, _lighthouse);
      case 'street':
        dreamy ? _village() : _city();
      case 'cafe':
        y.place(const Offset(330, 470), 1.1, _cafe);
      // 회사는 아직 실내를 그리지 않아, 빌딩 없이 단순한 바깥 배경만 둔다(2026-12-07 사용자 결정).
      // 사무실 빌딩 그림([_offices])은 지우지 않고 남겨 둔다.
      case 'office':
        break;
      case 'school':
        y.place(const Offset(320, 470), 1, _school);
      case 'park':
        break;
      default:
        // 장소를 말하지 않았으면 빌딩 거리를 지어내지 않는다.
        if (!dreamy) return;
        _cliff(const Offset(300, 410), 230);
        y.place(const Offset(300, 418), 0.92, _castle);
    }
  }

  static const _pavement = [
    Color(0xFFC9C2B8),
    Color(0xFFBDB5AA),
    Color(0xFFD6D0C6),
  ];
  static const _blocks = [
    [Color(0xFFD9CFC2), Color(0xFFCFC4B6), Color(0xFFE3DAD0)],
    [Color(0xFFC2B6B0), Color(0xFFB5A8A2), Color(0xFFCFC5BF)],
    [Color(0xFFB9C3C8), Color(0xFFABB6BC), Color(0xFFC8D0D4)],
    [Color(0xFFE2D2BD), Color(0xFFD6C4AD), Color(0xFFEADDCC)],
  ];

  /// 도시의 거리: 아파트와 상가가 늘어선 길.
  void _city() {
    var x = 10.0;
    var i = 0;
    while (x < 1190) {
      final w = y.between(110, 170);
      final h = y.between(170, 320);
      final colors = _blocks[i % _blocks.length];
      const bottom = 552.0;
      y.fill(
        box(x, bottom - h, x + w - 8, bottom, 2),
        colors,
        width: 6,
        angle: math.pi / 2,
        shadow: true,
        edge: darken(colors[1], 0.1),
      );
      // 창문
      for (var v = bottom - h + 22; v < bottom - 70; v += 34) {
        for (var u = x + 16; u < x + w - 24; u += 28) {
          y.knot(
            Offset(u + 4, v + 8),
            6,
            night && y.random.nextBool() ? Wool.butter : Wool.window,
          );
        }
      }
      // 1층 가게의 차양
      if (i.isEven) {
        final awning = y.pick(const [Wool.rose, Wool.cornflower, Wool.butter]);
        y.fill(
          polygon([
            Offset(x + 6, bottom - 62),
            Offset(x + w - 14, bottom - 62),
            Offset(x + w - 8, bottom - 44),
            Offset(x, bottom - 44),
          ]),
          [awning, darken(awning, 0.08)],
          width: 5,
          angle: math.pi / 2,
        );
      }
      x += w;
      i++;
    }
  }

  // ── 버스·지하철 안 ──

  static const _ceiling = [Color(0xFFF1EEE6), Color(0xFFE7E3D9)];
  static const _wall = [
    Color(0xFFE4E0D3),
    Color(0xFFDAD5C7),
    Color(0xFFEDE9DF),
  ];
  static const _floor = [
    Color(0xFF9C948A),
    Color(0xFF8E867C),
    Color(0xFFA9A196),
  ];
  static const _metal = [
    Color(0xFFC9CCD0),
    Color(0xFFB4B8BD),
    Color(0xFFE0E2E5),
  ];
  static const _busSeat = [
    Color(0xFF5F7FA8),
    Color(0xFF4F6E96),
    Color(0xFF7090B8),
  ];
  static const _subwaySeat = [
    Color(0xFF7FA37A),
    Color(0xFF6C9069),
    Color(0xFF93B58E),
  ];

  static const _vehicleScale = 1.45;
  static const _windowTop = 175.0;
  static const _windowBottom = 385.0;

  /// 통로 건너편을 바라본 버스·지하철 안: 창문 너머 거리, 좌석, 손잡이, 기둥.
  void _vehicle() {
    final bus = scene.background == 'bus';
    if (!silhouette) {
      y.fill(
        Path()..addRect(const Rect.fromLTWH(0, 0, 1200, 120)),
        _ceiling,
        width: 8,
      );
      y.fill(
        Path()..addRect(const Rect.fromLTWH(0, 120, 1200, 480)),
        _wall,
        width: 8,
        angle: math.pi / 2,
      );
      y.fill(
        Path()..addRect(const Rect.fromLTWH(0, 600, 1200, 200)),
        _floor,
        width: 9,
        angle: 0.04,
      );
    }
    // 창문과 바깥 풍경
    const panes = [
      (40.0, 290.0),
      (320.0, 570.0),
      (630.0, 880.0),
      (910.0, 1160.0),
    ];
    for (final (left, right) in panes) {
      _window(Rect.fromLTRB(left, _windowTop, right, _windowBottom));
    }
    if (!bus) {
      // 지하철 노선도 띠
      y.fill(box(330, 128, 870, 152, 4), const [Wool.cream], width: 5);
      y.cord(
        smooth(const [Offset(350, 140), Offset(850, 140)]),
        Wool.youngLeaf[0],
        5,
      );
      for (var x = 360.0; x <= 840; x += 60) {
        y.knot(Offset(x, 140), 5, Wool.white);
      }
    }
    // 좌석
    final seat = bus ? _busSeat : _subwaySeat;
    // 자수 도안에서는 좌석을 윤곽으로만 놓는다.
    void part(Path shape, List<Color> colors, {bool shadow = false}) =>
        silhouette
        ? y.cord(shape, colors[1], 6)
        : y.fill(shape, colors, width: 6, shadow: shadow, edge: colors[1]);
    if (bus) {
      for (final x in const [40.0, 210.0, 380.0, 640.0, 810.0, 980.0]) {
        part(box(x, 405, x + 150, 505, 16), seat, shadow: true);
        part(box(x - 6, 495, x + 156, 532, 10), seat);
        part(box(x + 10, 532, x + 140, 598, 4), const [
          Color(0xFF6E6A70),
          Color(0xFF5E5A60),
        ]);
      }
    } else {
      for (final (l, r) in const [(30.0, 570.0), (630.0, 1170.0)]) {
        part(box(l, 410, r, 500, 12), seat, shadow: true);
        part(box(l - 6, 495, r + 6, 532, 10), seat);
        part(box(l + 10, 532, r - 10, 598, 4), const [
          Color(0xFF8A8C90),
          Color(0xFF7A7C80),
        ]);
      }
    }
    // 손잡이 봉과 손잡이
    y.cord(smooth(const [Offset(10, 150), Offset(1190, 150)]), _metal[0], 7);
    for (var x = 80.0; x < 1180; x += 104) {
      y.cord(smooth([Offset(x, 150), Offset(x, 262)]), Wool.cream, 5);
      y.coil(Offset(x, 280), 15, [Wool.cream, _metal[1]], width: 4.5);
    }
    // 세로 기둥 (버스는 하차 벨)
    for (final x in const [588.0, 1176.0]) {
      y.cord(smooth([Offset(x, 150), Offset(x, 640)]), _metal[1], 9);
      if (bus) y.knot(Offset(x, 430), 9, Wool.red);
    }
    _vehicleRiders();
    _floating();
    if (dreamy) {
      for (var i = 0; i < 14; i++) {
        y.rosette(
          Offset(y.between(40, 1160), y.between(160, 380)),
          y.between(6, 10),
          y.pick(const [Wool.blush, Wool.rose, Wool.lilac, Wool.butter]),
        );
      }
    }
  }

  /// 창문 하나: 하늘과 건물, 날씨. 몽환적이면 하늘에 소용돌이가 감긴다.
  void _window(Rect pane) {
    final frame = box(pane.left, pane.top, pane.right, pane.bottom, 14);
    if (silhouette) {
      // 자수 도안에서는 창틀만 둘러 사람이 바탕에 묻히지 않게 한다.
      y.cord(frame, _metal[0], 9);
      return;
    }
    final sky = night
        ? Wool.nightSky
        : grey
        ? Wool.greySky
        : Wool.sky;
    y.fill(frame, sky, width: 8, angle: 0.05, wave: dreamy ? 10 : 0);
    if (dreamy) {
      y.coil(pane.center + Offset(y.jitter(40), -30), y.between(26, 40), [
        (night ? Wool.nightSwirl : Wool.skySwirl)[0],
        sky[1],
      ], width: 6);
    }
    // 지나가는 거리의 건물
    var x = pane.left + 8;
    while (x < pane.right - 20) {
      final w = y.between(40, 70);
      final h = y.between(50, 130);
      final r = math.min(x + w, pane.right - 8);
      y.fill(
        box(x, pane.bottom - h, r, pane.bottom - 4, 2),
        _blocks[y.random.nextInt(_blocks.length)],
        width: 5,
        angle: math.pi / 2,
      );
      for (var v = pane.bottom - h + 12; v < pane.bottom - 20; v += 22) {
        for (var u = x + 9; u < r - 8; u += 16) {
          y.knot(Offset(u, v), 3.4, night ? Wool.butter : Wool.window);
        }
      }
      x = r + 6;
    }
    if (weather == 'rain') {
      final drop = lighten(Wool.sea[0], 0.35);
      for (var i = 0; i < 14; i++) {
        final at = Offset(
          y.between(pane.left + 8, pane.right - 12),
          y.between(pane.top + 6, pane.bottom - 30),
        );
        y.cord(smooth([at, at + const Offset(-5, 18)]), drop, 3, within: frame);
      }
    } else if (weather == 'snow') {
      for (var i = 0; i < 16; i++) {
        y.knot(
          Offset(
            y.between(pane.left + 8, pane.right - 8),
            y.between(pane.top + 6, pane.bottom - 10),
          ),
          y.between(2.5, 4.5),
          Wool.white,
        );
      }
    }
    y.cord(frame, _metal[0], 9);
  }

  /// 버스·지하철 안의 사람들. 첫 사람은 앉고, 둘째부터는 손잡이를 잡고 선다.
  /// 둘 이상이면 서로를 바라본다.
  void _vehicleRiders() {
    final count = math.max(people, 1);
    final spots = switch (count) {
      1 => [(860.0, true)],
      2 => [(800.0, true), (965.0, false)],
      _ => [(740.0, true), (880.0, true), (1040.0, false)],
    };
    for (var i = 0; i < spots.length; i++) {
      final (x, sitting) = spots[i];
      final turn = spots.length == 1 ? 0.0 : (i == 0 ? 1.0 : -1.0);
      final variant = y.random.nextInt(80);
      y.place(
        Offset(x, sitting ? 600 : 652),
        _vehicleScale,
        () => personFront(
          y,
          variant,
          expression: scene.expression,
          sitting: sitting,
          reach: !sitting,
          turn: turn,
          coatColors: _outfit ?? _paletteCoat(i),
          hairColors: _hairColors,
          longHair: _longHair(i),
        ),
      );
    }
    final lap = Offset(spots.first.$1, 600 - 64 * _vehicleScale);
    // 접은 우산은 앉은 사람 곁에 기대 둔다.
    if (has('umbrella')) {
      final at = Offset(spots.first.$1 - 78, 598);
      y.cord(smooth([at, at + const Offset(10, -150)]), Wool.ink, 4);
      y.fill(
        smooth([
          at + const Offset(6, -40),
          at + const Offset(18, -140),
          at + const Offset(2, -140),
        ], closed: true),
        const [Wool.cornflower],
        width: 5,
        angle: math.pi / 2,
      );
    }
    // 손에 든 물건은 무릎 위에
    final items = _handItems(2);
    for (var i = 0; i < items.length; i++) {
      final variant = y.random.nextInt(6);
      y.place(
        lap + Offset(i * 46.0 - 20, 0),
        0.8,
        () => handItem(y, items[i], variant),
      );
    }
    // 동물은 발치에
    var spot = 0;
    for (final name in objects) {
      if (!_animals.contains(name) || spot >= 2) continue;
      final at = Offset(spots.last.$1 + 90 + spot * 70, 650);
      final variant = y.random.nextInt(6);
      spot++;
      y.place(at, 1, switch (name) {
        'cat' => () => cat(y, variant),
        'dog' => () => dog(y, variant),
        'rabbit' => () => rabbit(y, variant),
        _ => () => deer(y, variant),
      });
    }
  }

  void _cliff(Offset top, double half) {
    final edge = <Offset>[
      Offset(top.dx - half - 70, 720),
      Offset(top.dx - half - 20, top.dy + 120),
      Offset(top.dx - half + 10, top.dy + 30),
      for (var i = 1; i < 6; i++)
        Offset(top.dx - half + i * half / 3, top.dy + y.between(-10, 12)),
      Offset(top.dx + half + 10, top.dy + 40),
      Offset(top.dx + half + 50, top.dy + 150),
      Offset(top.dx + half + 90, 720),
    ];
    final shape = smooth(edge, closed: true);
    double line(double x) {
      for (var i = 0; i < edge.length - 1; i++) {
        if (x <= edge[i + 1].dx) {
          final t = ((x - edge[i].dx) / (edge[i + 1].dx - edge[i].dx)).clamp(
            0.0,
            1.0,
          );
          return edge[i].dy + (edge[i + 1].dy - edge[i].dy) * t;
        }
      }
      return edge.last.dy;
    }

    y.contour(shape, line, Wool.cliff, width: 8, ripple: 6);
    // 절벽 틈의 풀과 꽃
    for (var i = 0; i < 7; i++) {
      final x = top.dx - half - 20 + i * (half * 2 + 40) / 6;
      y.coil(Offset(x, line(x) + y.between(30, 120)), y.between(10, 16), [
        Wool.youngLeaf[i % 3],
        Wool.meadow[1],
      ], width: 5);
      if (i.isOdd) {
        y.knot(Offset(x + 12, line(x) + y.between(40, 110)), 5, Wool.blush);
      }
    }
  }

  void _castle() {
    const towers = [
      (-150.0, 38.0, 120.0, 0),
      (-104.0, 46.0, 170.0, 1),
      (-52.0, 44.0, 120.0, 2),
      (60.0, 42.0, 220.0, 0),
      (112.0, 50.0, 140.0, 1),
      (156.0, 36.0, 180.0, 2),
    ];
    final roofs = [Wool.roofRose, Wool.roofGold, Wool.roofBlue];
    y.fill(
      box(-172, -90, 176, 0, 2),
      Wool.stone,
      width: 6,
      angle: math.pi / 2,
      shadow: true,
      edge: Wool.stone[1],
    );
    for (var x = -168.0; x < 176; x += 22) {
      y.fill(box(x, -104, x + 12, -88, 2), Wool.stone, width: 4);
    }
    // 가운데의 큰 성채
    y.fill(
      box(-30, -200, 40, -60, 2),
      Wool.stone,
      width: 6,
      angle: math.pi / 2,
      shadow: true,
      edge: Wool.stone[1],
    );
    y.fill(
      polygon(const [Offset(-40, -196), Offset(5, -290), Offset(50, -196)]),
      Wool.roofRose,
      width: 6,
      angle: 0.5,
      edge: darken(Wool.roofRose[0], 0.15),
    );
    for (final t in towers) {
      final (x, w, h, roof) = t;
      y.fill(
        box(x - w / 2, -h, x + w / 2, 0, 2),
        Wool.stone,
        width: 6,
        angle: math.pi / 2,
        shadow: true,
        edge: Wool.stone[1],
      );
      y.fill(
        polygon([
          Offset(x - w / 2 - 6, -h + 2),
          Offset(x, -h - w * 1.3),
          Offset(x + w / 2 + 6, -h + 2),
        ]),
        roofs[roof],
        width: 5,
        angle: 0.5,
        edge: darken(roofs[roof][0], 0.15),
      );
      for (var v = -h + 26; v < -40; v += 34) {
        y.fill(
          box(x - 5, v, x + 5, v + 16, 5),
          [Wool.window],
          width: 3.5,
          angle: math.pi / 2,
        );
      }
      if (h > 160) {
        final tip = Offset(x, -h - w * 1.3);
        y.cord(smooth([tip, tip - const Offset(0, 26)]), Wool.trunk[1], 3);
        y.fill(
          polygon([
            tip - const Offset(0, 26),
            tip + const Offset(22, -20),
            tip - const Offset(0, 14),
          ]),
          [Wool.red],
          width: 3.5,
        );
      }
    }
    y.fill(
      box(-14, -54, 24, 0, 18),
      [Wool.door, darken(Wool.door, 0.1)],
      width: 4.5,
      angle: math.pi / 2,
    );
    for (var i = 0; i < 8; i++) {
      y.coil(Offset(-170 + i * 50 + y.jitter(10), -4), y.between(14, 22), [
        Wool.leaves[i % 4],
        Wool.hill[0],
      ], width: 6);
    }
  }

  void _village() {
    final roofs = [Wool.roofRose, Wool.roofRose, Wool.roofGold, Wool.roofBlue];
    for (var i = 0; i < 5; i++) {
      final at = Offset(
        90 + i * 104 + y.jitter(12),
        470 + (i % 2) * 22 + y.jitter(6),
      );
      y.place(
        at,
        y.between(0.75, 0.95),
        () => house(
          y,
          y.between(78, 100),
          y.between(56, 80),
          roofs[i % roofs.length],
          chimney: i.isEven,
        ),
      );
      if (i.isOdd) {
        // 사이프러스
        final x = at.dx + 56;
        y.fill(
          smooth([
            Offset(x, at.dy),
            Offset(x - 13, at.dy - 70),
            Offset(x, at.dy - 150),
            Offset(x + 13, at.dy - 70),
          ], closed: true),
          Wool.pine,
          width: 5,
          angle: math.pi / 2,
          shadow: true,
        );
      }
    }
  }

  void _cafe() {
    house(y, 230, 130, Wool.roofRose, chimney: false);
    // 줄무늬 차양
    for (var i = 0; i < 8; i++) {
      final x = -110.0 + i * 27.5;
      y.fill(
        polygon([
          Offset(x, -104),
          Offset(x + 27.5, -104),
          Offset(x + 32, -78),
          Offset(x - 4, -78),
        ]),
        [i.isEven ? Wool.rose : Wool.cream],
        width: 5,
        angle: math.pi / 2,
      );
    }
    y.coil(const Offset(0, -150), 22, const [
      Wool.cream,
      Wool.white,
    ], width: 4.5);
    y.place(const Offset(0, -140), 0.32, () => cup(y));
  }

  // 지금은 회사 배경에서 쓰지 않지만 지우지 않는 그림이다.
  // ignore: unused_element
  void _offices() {
    const blocks = [
      (-110.0, 90.0, 190.0),
      (0.0, 100.0, 270.0),
      (108.0, 86.0, 220.0),
    ];
    for (final (x, w, h) in blocks) {
      y.fill(
        box(x - w / 2, -h, x + w / 2, 0, 2),
        Wool.greySky,
        width: 6,
        angle: math.pi / 2,
        shadow: true,
        edge: Wool.greySwirl[0],
      );
      for (var v = -h + 18; v < -20; v += 30) {
        for (var u = x - w / 2 + 16; u < x + w / 2 - 12; u += 24) {
          y.knot(
            Offset(u + 4, v + 8),
            5,
            y.random.nextInt(4) == 0 ? Wool.butter : Wool.window,
          );
        }
      }
    }
  }

  void _school() {
    house(y, 280, 120, Wool.roofBlue, chimney: false);
    y.fill(
      box(-32, -250, 32, -110, 2),
      Wool.stone,
      width: 6,
      angle: math.pi / 2,
      shadow: true,
      edge: Wool.stone[1],
    );
    y.fill(
      polygon(const [Offset(-42, -246), Offset(0, -310), Offset(42, -246)]),
      Wool.roofBlue,
      width: 5,
      angle: 0.5,
    );
    y.coil(const Offset(0, -200), 22, const [Wool.white, Wool.cream], width: 4);
    y.cord(smooth(const [Offset(0, -200), Offset(0, -214)]), Wool.ink, 3);
    y.cord(smooth(const [Offset(0, -200), Offset(10, -200)]), Wool.ink, 3);
  }

  void _lighthouse() {
    for (var i = 0; i < 5; i++) {
      final top = -i * 34.0;
      final half = 30 - i * 3.0;
      y.fill(
        polygon([
          Offset(-half, top),
          Offset(half, top),
          Offset(half - 3, top - 34),
          Offset(-half + 3, top - 34),
        ]),
        [i.isEven ? Wool.red : Wool.white],
        width: 5,
        angle: 0.1,
        shadow: i == 0,
      );
    }
    y.fill(
      box(-20, -210, 20, -170, 4),
      [Wool.butter, Wool.sun[0]],
      width: 4,
      angle: math.pi / 2,
    );
    y.fill(
      polygon(const [Offset(-26, -208), Offset(0, -240), Offset(26, -208)]),
      Wool.roofRose,
      width: 4,
    );
  }

  void _leftTrees() {
    if (sea) return;
    for (final (x, base, h) in [
      (480.0, 500.0, 150.0),
      (530.0, 480.0, 120.0),
      (570.0, 510.0, 140.0),
    ]) {
      y.place(Offset(x + y.jitter(8), base), h / 150, _pine);
    }
    final birch = Offset(420 + y.jitter(10), 560);
    y.ribbon(
      smooth([
        birch,
        birch + const Offset(4, -90),
        birch + const Offset(-2, -170),
      ]),
      (t) => 9 - t * 4,
      Wool.birch,
      width: 5,
    );
    for (var i = 0; i < 5; i++) {
      y.cord(
        smooth([
          birch + Offset(-6, -20.0 - i * 30),
          birch + Offset(4, -24.0 - i * 30),
        ]),
        Wool.ink,
        3,
      );
    }
    for (final at in const [
      Offset(-24, -170),
      Offset(20, -186),
      Offset(0, -216),
      Offset(-30, -132),
      Offset(28, -140),
    ]) {
      y.coil(birch + at, y.between(20, 30), Wool.youngLeaf, width: 6);
    }
  }

  void _pine() {
    y.ribbon(
      smooth(const [Offset(0, 0), Offset(0, -26)]),
      (t) => 6,
      Wool.trunk,
      width: 5,
    );
    for (var i = 0; i < 4; i++) {
      final base = -18.0 - i * 30;
      final half = 46 - i * 9.0;
      y.fill(
        polygon([
          Offset(-half, base),
          Offset(0, base - 56),
          Offset(half, base),
        ]),
        Wool.pine,
        width: 5.5,
        angle: i.isEven ? 0.5 : -0.5,
        shadow: i == 0,
        edge: darken(Wool.pine[0], 0.1),
      );
    }
  }

  // ── 오른쪽 쪽: 큰 나무와 인물 ──

  void _bigTree() {
    y.ribbon(
      smooth(const [
        Offset(1160, 640),
        Offset(1140, 460),
        Offset(1100, 310),
        Offset(1074, 180),
        Offset(1000, 96),
      ]),
      (t) => 42 - t * 26,
      Wool.trunk,
      width: 8,
    );
    y.ribbon(
      smooth(const [
        Offset(1090, 250),
        Offset(1010, 210),
        Offset(900, 200),
        Offset(800, 236),
      ]),
      (t) => 13 - t * 7,
      Wool.trunk,
      width: 6,
    );
    for (var i = 0; i < 15; i++) {
      final at = Offset(y.between(760, 1210), y.between(10, 200));
      y.coil(at, y.between(32, 56), [
        Wool.leaves[i % 4],
        Wool.leaves[(i + 1) % 4],
        Wool.youngLeaf[i % 3],
      ], width: 7);
    }
    // 늘어진 가지
    for (var i = 0; i < 9; i++) {
      final x = 790 + i * 44 + y.jitter(12);
      final start = Offset(x, y.between(190, 230));
      final end = Offset(x + y.jitter(14), start.dy + y.between(60, 120));
      y.cord(
        smooth([
          start,
          Offset((start.dx + end.dx) / 2 + 8, (start.dy + end.dy) / 2),
          end,
        ]),
        Wool.trunk[2],
        3,
      );
      for (var k = 1; k <= 3; k++) {
        final p = Offset.lerp(start, end, k / 3.4)!;
        y.leaf(
          p,
          math.pi / 2 + (k.isEven ? 0.7 : -0.7),
          20,
          Wool.leaves[(i + k) % 4],
          fat: 0.32,
        );
      }
    }
    if (!night) y.place(const Offset(850, 204), 1.1, () => bluebird(y, 0));
  }

  void _middle() {
    // 주인공이 오른쪽 가운데에 크게 서므로 집·나무는 왼쪽 쪽에 둔다.
    if (has('house') && !interior) {
      y.place(
        const Offset(300, 560),
        0.75,
        () => house(y, 150, 110, Wool.roofRose),
      );
    }
    if (has('tree') && !interior) {
      y.place(const Offset(470, 600), 1.1, () => roundTree(y));
    }
    // 누워 있으면 침대는 인물과 함께 크게 그린다.
    if (has('bed') && pose != 'lie') {
      y.place(const Offset(330, 700), 1.6, () => bed(y));
    }
    _props();
    for (final (name, at) in [
      ('bus', const Offset(330, 720)),
      ('car', const Offset(340, 726)),
      ('bicycle', const Offset(420, 740)),
    ]) {
      if (has(name)) {
        y.place(at, 1, switch (name) {
          'bus' => () => bus(y),
          'car' => () => car(y),
          _ => () => bicycle(y),
        });
      }
    }
  }

  /// 자유 요청의 배경 소품(2026-12-07): 시계·화분·액자·조명. 인물이 선 오른쪽을 비워 왼쪽에 둔다.
  void _props() {
    if (has('clock')) {
      // 교실 벽에는 이미 시계가 있다.
      if (interior && scene.background != 'school') {
        y.place(const Offset(880, 196), 1.1, () => clock(y));
      } else if (!interior) {
        y.place(const Offset(480, 700), 1, () => clock(y, pole: true));
      }
    }
    if (has('frame')) {
      // 실내에서는 칠판·메뉴판·창문을 피해 가운데 벽에 건다.
      y.place(
        interior
            ? Offset(
                scene.background == 'school' ? 560 : 530,
                scene.background == 'school' ? 520 : 390,
              )
            : const Offset(150, 760),
        interior ? 1.0 : 1.1,
        () => frame(y),
      );
    }
    if (has('lamp')) {
      y.place(
        interior ? const Offset(80, 760) : const Offset(60, 740),
        1,
        () => lamp(y, street: !interior),
      );
    }
    if (has('plant')) {
      y.place(const Offset(560, 770), 1.1, () => plant(y));
    }
  }

  /// 인물이 그림의 주인공이다. 크게, 오른쪽 쪽 가운데에 세우고, 말한 수만큼 그린다.
  void _figures() {
    final n = people;
    final scale = switch (n) {
      <= 2 => 2.3,
      3 => 1.95,
      _ => 1.5,
    };
    final k = scale / 1.08;
    final dance = pose == 'dance';
    final lying = pose == 'lie';
    var spacing = (dance ? 140.0 : 100.0) * scale;
    if (n > 1) spacing = math.min(spacing, 540 / (n - 1));
    const center = 880.0;
    final xs = [
      for (var i = 0; i < n; i++) center + (i - (n - 1) / 2) * spacing,
    ];
    // 자유 요청의 옷 색이 참고 사진의 색보다 앞선다.
    final coat =
        _outfit ??
        (tint == null
            ? null
            : [tint!, darken(tint!, 0.14), lighten(tint!, 0.14)]);

    if (lying && n > 0) {
      _lyingDown(coat ?? _paletteCoat(0));
    }
    // 앉은 사람은 의자에 앉힌다(의자를 먼저 그려 사람 뒤에 둔다). 밖에서도 의자에 앉는다.
    if (pose == 'sit' && !lying) {
      for (final x in xs) {
        final s = scale;
        y.fill(
          box(x - 50 * s, _feet - 150 * s, x + 50 * s, _feet - 52 * s, 6 * s),
          Wool.trunk,
          width: 7,
          shadow: true,
        );
        y.fill(
          box(x - 58 * s, _feet - 58 * s, x + 58 * s, _feet - 46 * s, 3 * s),
          Wool.trunk,
          width: 6,
        );
        for (final leg in [x - 50 * s, x + 50 * s]) {
          y.cord(
            smooth([Offset(leg, _feet - 46 * s), Offset(leg, _feet + 6)]),
            Wool.trunk[2],
            6 * s,
          );
        }
      }
    }
    for (var i = lying ? 1 : 0; i < xs.length; i++) {
      final variant = y.random.nextInt(80);
      // 누운 사람 곁의 다른 사람은 침대 왼쪽에 선다.
      final x = lying ? 600 - i * spacing * 0.8 : xs[i];
      final turn = xs.length == 1
          ? 0.0
          : i == 0
          ? 1.0
          : i == xs.length - 1
          ? -1.0
          : 0.0;
      y.place(
        Offset(x, _feet),
        scale,
        rotate: dance ? (i.isEven ? -0.07 : 0.07) : 0,
        () => personFront(
          y,
          variant,
          expression: scene.expression,
          sitting: pose == 'sit',
          squat: pose == 'squat',
          dance: dance,
          turn: turn,
          // 옷 색: 자유 요청 > 참고 사진(주인공) > 색 조합 > 기본.
          coatColors:
              _outfit ?? (i == 0 && coat != null ? coat : _paletteCoat(i)),
          hairColors: _hairColors,
          longHair: _longHair(i),
        ),
      );
    }
    if (has('umbrella') && !interior) {
      final mid = xs.isEmpty ? center : (xs.first + xs.last) / 2;
      final width = xs.isEmpty ? 200.0 : (xs.last - xs.first) / k + 230;
      y.place(Offset(mid, _feet - 80 * k), k, () => umbrella(y, width, 260));
    }

    // 동물은 말한 수만큼 인물 양옆 바닥에. 사람과 비슷한 비율로 크게.
    final left = lying ? 600.0 : (xs.isEmpty ? center : xs.first) - 70 * scale;
    final right = lying ? 1200.0 : (xs.isEmpty ? center : xs.last) + 70 * scale;
    final spots = <Offset>[
      for (var j = 0; j < 4; j++) ...[
        Offset(left - 60 - j * 150, _feet + 8),
        if (!lying) Offset(right + 60 + j * 150, _feet + 8),
      ],
    ].where((at) => at.dx > 90 && at.dx < 1110).toList();
    var spot = 0;
    for (final name in objects) {
      if (!_animals.contains(name) || spot >= spots.length) continue;
      final at = spots[spot++];
      final flip = at.dx > center;
      final variant = y.random.nextInt(6);
      y.place(
        at,
        (name == 'deer' ? 0.9 : 1) * k * 0.95,
        flip: flip,
        switch (name) {
          'cat' => () => cat(y, variant),
          'dog' => () => dog(y, variant),
          'rabbit' => () => rabbit(y, variant),
          _ => () => deer(y, variant),
        },
      );
    }
    if (has('bird')) y.place(const Offset(690, 150), 1.3, () => bluebird(y, 1));

    // 소풍 담요 위의 물건들
    final items = _handItems(4);
    if (items.isEmpty) return;
    // 몽환적이거나 공원이면 소풍 담요 위에, 아니면 사람들 손 높이에 든다.
    final picnic = (dreamy || green) && !lying;
    if (picnic) {
      final blanket = Path()
        ..addOval(
          Rect.fromCenter(
            center: const Offset(880, 772),
            width: 430,
            height: 52,
          ),
        );
      y.fill(
        blanket,
        const [Wool.blush, Wool.cream],
        width: 7,
        angle: 0.03,
        shadow: true,
        edge: Wool.rose,
      );
    }
    final standing = [
      for (var i = lying ? 1 : 0; i < xs.length; i++)
        lying ? 600 - i * spacing * 0.8 : xs[i],
    ];
    // 앉거나 쪼그리면 몸이 내려온 만큼 손도 낮다.
    final handUp = switch (pose) {
      'sit' => 48.0,
      'squat' => 20.0,
      _ => 70.0,
    };
    final hands = [
      for (final x in standing.isEmpty ? const [880.0] : standing) ...[
        Offset(x - 41 * scale, _feet - handUp * scale),
        Offset(x + 41 * scale, _feet - handUp * scale),
      ],
    ];
    // 오른손부터 한 사람씩 채우고, 그다음 왼손에 든다. 한 손에 두 개를 겹쳐 들지 않는다.
    final order = [
      for (var h = 1; h < hands.length; h += 2) hands[h],
      for (var h = 0; h < hands.length; h += 2) hands[h],
    ];
    for (var i = 0; i < items.length; i++) {
      final at = picnic || dance
          ? Offset(880 + (i - (items.length - 1) / 2) * 96, 774)
          : order[i % order.length];
      final variant = y.random.nextInt(6);
      y.place(
        at,
        picnic || dance ? 1.0 : 0.62 * k,
        () => handItem(y, items[i], variant),
      );
    }
  }

  /// 엎드려 누운 주인공(2026-12-07 사용자 요청). 방이거나 침대를 말했으면 침대 위에,
  /// 아니면 바닥에 편 돗자리 위에 엎드린다.
  void _lyingDown(List<Color>? coat) {
    final variant = y.random.nextInt(80);
    void body(Offset at, double scale) => y.place(
      at,
      scale,
      () => personProne(
        y,
        variant,
        expression: scene.expression,
        coatColors: coat,
        hairColors: _hairColors,
        longHair: _longHair(0),
      ),
    );
    if (has('bed') || scene.background == 'room') {
      const at = Offset(880, _feet);
      const bedScale = 3.3;
      y.place(at, bedScale, () => bed(y));
      body(const Offset(872, 606), 1.6);
      return;
    }
    // 돗자리
    y.fill(
      Path()..addOval(
        Rect.fromCenter(center: const Offset(870, 752), width: 560, height: 64),
      ),
      const [Wool.blush, Wool.cream],
      width: 7,
      angle: 0.03,
      shadow: true,
      edge: Wool.rose,
    );
    body(const Offset(850, 748), 1.9);
  }

  // ── 방·연습실 안 ──

  static const _wood = [
    Color(0xFFC79A6E),
    Color(0xFFB9895D),
    Color(0xFFD4AA80),
  ];
  static const _roomWall = [
    Color(0xFFF1E3D3),
    Color(0xFFE9D8C5),
    Color(0xFFF6EBDD),
  ];
  static const _studioWall = [
    Color(0xFFE6E1EA),
    Color(0xFFDCD6E2),
    Color(0xFFEFEBF2),
  ];
  static const _cafeWall = [
    Color(0xFFEBD9C3),
    Color(0xFFE2CDB4),
    Color(0xFFF2E4D1),
  ];
  static const _classWall = [
    Color(0xFFE5EADB),
    Color(0xFFDBE2CF),
    Color(0xFFEEF1E6),
  ];
  static const _restaurantWall = [
    Color(0xFFF0DCCB),
    Color(0xFFE8CDB8),
    Color(0xFFF6E7DA),
  ];
  static const _board = [
    Color(0xFF4F6B57),
    Color(0xFF45604D),
    Color(0xFF5A7762),
  ];
  static const _mirror = [
    Color(0xFFD5E2E8),
    Color(0xFFC6D7E0),
    Color(0xFFE3ECEF),
  ];

  void _interior() {
    final place = scene.background;
    final studio = place == 'studio';
    // 벽: 참고 사진의 색, 없으면 색 조합에서 가장 밝은 색을 연하게.
    final lightest = _palette?.reduce(
      (a, b) => a.computeLuminance() >= b.computeLuminance() ? a : b,
    );
    final tinted = tint ?? (lightest == null ? null : darken(lightest, 0.35));
    final wall = tinted == null
        ? switch (place) {
            'studio' => _studioWall,
            'cafe' => _cafeWall,
            'school' => _classWall,
            'restaurant' => _restaurantWall,
            _ => _roomWall,
          }
        : [lighten(tinted, 0.72), lighten(tinted, 0.64), lighten(tinted, 0.8)];
    const floorTop = 560.0;
    if (!silhouette) {
      y.fill(
        Path()..addRect(const Rect.fromLTWH(0, 0, 1200, floorTop + 4)),
        wall,
        width: 10,
        angle: math.pi / 2,
        wave: 2,
      );
      y.fill(
        Path()..addRect(const Rect.fromLTWH(0, floorTop, 1200, 240)),
        _wood,
        width: 8,
        angle: 0.02,
      );
      for (var v = floorTop + 40; v < 800; v += 46) {
        y.cord(
          smooth([Offset(0, v), Offset(1200, v + 4)]),
          darken(_wood[1], 0.12),
          3,
        );
      }
    }
    if (studio) {
      // 연습실: 벽 가득한 거울과 손잡이 봉(바).
      for (var x = 60.0; x < 1140; x += 270) {
        y.fill(
          box(x, 90, x + 250, floorTop - 20, 3),
          _mirror,
          width: 7,
          angle: math.pi / 2,
          shadow: true,
          edge: Wool.stone[1],
        );
        y.cord(
          smooth([Offset(x + 40, 140), Offset(x + 110, 220)]),
          Wool.white,
          4,
        );
      }
      y.cord(
        smooth(const [Offset(20, 400), Offset(1180, 400)]),
        Wool.trunk[1],
        10,
      );
      for (var x = 90.0; x < 1180; x += 270) {
        y.cord(smooth([Offset(x, 400), Offset(x, 430)]), Wool.trunk[3], 6);
      }
      return;
    }
    switch (place) {
      case 'cafe':
        _cafeInside(floorTop);
        return;
      case 'school':
        _classroom(floorTop);
        return;
      case 'restaurant':
        _restaurantInside(floorTop);
        return;
    }
    // 방: 왼쪽 쪽의 창문과 커튼, 작은 액자.
    final pane = night
        ? Wool.nightSky
        : grey
        ? Wool.greySky
        : Wool.sky;
    y.fill(box(120, 110, 420, 390, 4), pane, width: 8, angle: 0.06);
    if (night) _orb(const Offset(330, 190), 34, Wool.moon);
    for (final rect in [
      const Rect.fromLTRB(112, 102, 428, 112),
      const Rect.fromLTRB(112, 388, 428, 398),
      const Rect.fromLTRB(265, 110, 275, 390),
    ]) {
      y.fill(Path()..addRect(rect), Wool.birch, width: 5);
    }
    for (final side in const [-1.0, 1.0]) {
      final x = side < 0 ? 96.0 : 444.0;
      y.ribbon(
        smooth([Offset(x, 96), Offset(x + 10 * side, 260), Offset(x, 420)]),
        (t) => 26 + t * 8,
        const [Wool.blush, Wool.rose, Wool.cream],
        width: 6,
      );
    }
    y.fill(
      box(500, 170, 580, 260, 3),
      const [Wool.cream, Wool.white],
      width: 5,
      shadow: true,
      edge: Wool.trunk[1],
    );
  }

  /// 천장에서 내려온 둥근 등.
  void _pendant(double x, double drop, List<Color> shade) {
    y.cord(smooth([Offset(x, 0), Offset(x, drop)]), Wool.ink, 3);
    y.fill(
      polygon([
        Offset(x - 46, drop + 44),
        Offset(x - 22, drop),
        Offset(x + 22, drop),
        Offset(x + 46, drop + 44),
      ]),
      shade,
      width: 6,
      shadow: true,
      edge: darken(shade[0], 0.2),
    );
    y.fill(ring(Offset(x, drop + 50), 11), Wool.moon, width: 4);
  }

  /// 카페: 왼쪽 쪽에 메뉴판과 커피 계산대, 위에는 둥근 등.
  void _cafeInside(double floorTop) {
    y.fill(
      box(70, 90, 400, 300, 6),
      _board,
      width: 8,
      shadow: true,
      edge: Wool.trunk[1],
    );
    for (var v = 140.0; v < 280; v += 34) {
      y.cord(smooth([Offset(110, v), Offset(250, v + 2)]), Wool.cream, 3);
      y.cord(smooth([Offset(320, v), Offset(360, v)]), Wool.butter, 3);
    }
    // 계산대와 커피 머신, 잔
    y.fill(
      box(40, floorTop - 150, 540, floorTop + 90, 6),
      Wool.trunk,
      width: 8,
      shadow: true,
      edge: darken(Wool.trunk[0], 0.2),
    );
    y.fill(box(30, floorTop - 166, 550, floorTop - 146, 4), const [
      Wool.cream,
      Wool.white,
    ], width: 5);
    y.fill(
      box(90, floorTop - 300, 230, floorTop - 166, 10),
      _metal,
      width: 6,
      shadow: true,
      edge: Wool.stone[2],
    );
    y.fill(box(120, floorTop - 260, 200, floorTop - 230, 6), _board, width: 4);
    // 계산대 위 잔은 카페라는 장소의 표시다. 기록에 없는 일(생일 케이크 등)은 올리지 않는다.
    y.place(Offset(360, floorTop - 168), 1.0, () => cup(y));
    for (final x in const [260.0, 720.0, 1060.0]) {
      _pendant(x, 70, const [Wool.butter, Color(0xFFDDB04E), Wool.cream]);
    }
  }

  /// 교실: 칠판과 시계, 왼쪽 쪽에 책상 두 개.
  void _classroom(double floorTop) {
    y.fill(
      box(60, 80, 640, 340, 4),
      _board,
      width: 9,
      shadow: true,
      edge: Wool.trunk[1],
    );
    y.fill(box(50, 340, 650, 356, 3), Wool.trunk, width: 5);
    // 칠판의 분필 글씨
    for (final (from, to) in const [
      (Offset(110, 140), Offset(330, 150)),
      (Offset(110, 200), Offset(420, 196)),
      (Offset(110, 260), Offset(280, 266)),
    ]) {
      y.cord(
        smooth([from, Offset((from.dx + to.dx) / 2, from.dy - 8), to]),
        Wool.white,
        4,
      );
    }
    // 시계
    y.fill(
      ring(const Offset(1010, 150), 54),
      const [Wool.white, Wool.cream],
      width: 5,
      shadow: true,
      edge: Wool.ink,
    );
    y.cord(smooth(const [Offset(1010, 150), Offset(1010, 112)]), Wool.ink, 4);
    y.cord(smooth(const [Offset(1010, 150), Offset(1036, 160)]), Wool.ink, 4);
    // 책상과 의자
    for (final x in const [70.0, 320.0]) {
      y.fill(
        box(x, floorTop - 10, x + 190, floorTop + 14, 3),
        Wool.trunk,
        width: 6,
        shadow: true,
      );
      for (final leg in [x + 16, x + 170]) {
        y.cord(
          smooth([Offset(leg, floorTop + 14), Offset(leg, floorTop + 150)]),
          _metal[1],
          7,
        );
      }
      y.fill(
        box(x + 60, floorTop - 70, x + 130, floorTop - 10, 4),
        Wool.birch,
        width: 5,
      );
    }
    y.place(Offset(160, floorTop - 14), 0.9, () => book(y));
  }

  /// 식당: 왼쪽 쪽에 식탁보를 씌운 식탁과 음식, 벽에는 액자, 위에는 등.
  void _restaurantInside(double floorTop) {
    y.fill(
      box(110, 120, 300, 260, 3),
      const [Wool.cream, Wool.white],
      width: 5,
      shadow: true,
      edge: Wool.trunk[1],
    );
    y.fill(box(130, 140, 280, 240, 2), Wool.youngLeaf, width: 5);
    y.fill(
      box(360, 150, 500, 250, 3),
      const [Wool.cream, Wool.white],
      width: 5,
      shadow: true,
      edge: Wool.trunk[1],
    );
    y.fill(box(380, 170, 480, 230, 2), const [
      Wool.peach,
      Wool.blush,
    ], width: 5);
    // 식탁
    final top = floorTop + 10;
    y.fill(
      polygon([
        Offset(40, top),
        Offset(560, top),
        Offset(580, top + 120),
        Offset(20, top + 120),
      ]),
      const [Wool.white, Wool.cream],
      width: 6,
      shadow: true,
      edge: Wool.rose,
    );
    for (var x = 60.0; x < 560; x += 60) {
      y.cord(
        smooth([Offset(x, top + 4), Offset(x - 4, top + 116)]),
        Wool.blush,
        4,
      );
    }
    for (final x in const [70.0, 520.0]) {
      y.cord(
        smooth([Offset(x, top + 120), Offset(x, top + 230)]),
        Wool.trunk[2],
        9,
      );
    }
    y.place(Offset(200, top + 20), 1.1, () => food(y));
    y.place(Offset(400, top + 20), 1.0, () => cup(y));
    for (final x in const [300.0, 740.0, 1080.0]) {
      _pendant(x, 60, const [Wool.rose, Wool.berry, Wool.blush]);
    }
  }

  // ── 앞쪽 꽃과 떠다니는 것 ──

  void _foreground() {
    // 장미 덤불과 가장자리 꽃은 몽환적일 때만. 일기에 나온 꽃은 언제나 그린다.
    // 손에 든 꽃은 손에만 그린다.
    final flower = has('flower') && !scene.held.contains('flower');
    if (!dreamy) {
      if (flower) {
        y.place(const Offset(1120, 770), 1.1, () => flowers(y));
      }
      return;
    }
    // 왼쪽 아래 꽃 덤불
    for (var i = 0; i < 7; i++) {
      y.leaf(
        Offset(y.between(10, 250), y.between(730, 800)),
        y.between(-2.8, -0.4),
        y.between(34, 50),
        Wool.leaves[i % 4],
      );
    }
    for (var i = 0; i < 6; i++) {
      final at = Offset(30 + i * 40 + y.jitter(12), y.between(700, 770));
      if (i.isEven) {
        y.rosette(
          at,
          y.between(18, 24),
          y.pick(const [Wool.rose, Wool.blush, Wool.berry]),
        );
      } else {
        y.flower(at, y.between(20, 26), y.pick(Wool.flowers), Wool.butter);
      }
    }
    if (flower) y.place(const Offset(1120, 770), 1.1, () => flowers(y));
    // 오른쪽 아래 가장자리의 작은 꽃
    for (var i = 0; i < 5; i++) {
      y.rosette(
        Offset(620 + i * 130 + y.jitter(20), y.between(772, 792)),
        y.between(9, 13),
        y.pick(const [Wool.blush, Wool.rose, Wool.lilac]),
      );
    }
  }

  void _floating() {
    final floaters = [
      for (final name in objects)
        if (const {'heart', 'note', 'balloon'}.contains(name)) name,
    ];
    // 크게 선 인물의 머리 위 빈 하늘에 띄운다.
    const spots = [Offset(700, 140), Offset(1090, 150), Offset(900, 80)];
    for (var i = 0; i < floaters.length && i < spots.length; i++) {
      y.place(spots[i], 0.9, switch (floaters[i]) {
        'heart' => () => heart(y),
        'note' => () => note(y),
        _ => () => balloon(y),
      });
    }
  }

  void _weatherFx() {
    if (weather == 'rain') {
      final drop = lighten(Wool.sea[0], 0.25);
      for (var i = 0; i < 90; i++) {
        final at = Offset(y.between(0, 1200), y.between(10, 760));
        y.cord(smooth([at, at + const Offset(-7, 24)]), drop, 3.4);
      }
    } else if (weather == 'snow') {
      for (var i = 0; i < 110; i++) {
        y.knot(
          Offset(y.between(0, 1200), y.between(10, 780)),
          y.between(3, 6),
          Wool.white,
        );
      }
    }
  }
}
