import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// 실 한 가닥(또는 매듭 하나)을 놓는 동작.
typedef Stitch = void Function(Canvas canvas);

Color darken(Color color, double amount) =>
    Color.lerp(color, const Color(0xFF2A1B16), amount)!;

Color lighten(Color color, double amount) =>
    Color.lerp(color, const Color(0xFFFFFBF2), amount)!;

/// 부드럽게 이어지는 선. [closed] 면 둥근 도형이 된다.
Path smooth(List<Offset> points, {bool closed = false}) {
  Offset mid(Offset a, Offset b) => (a + b) / 2;
  final path = Path();
  if (closed) {
    final start = mid(points.last, points.first);
    path.moveTo(start.dx, start.dy);
    for (var i = 0; i < points.length; i++) {
      final next = mid(points[i], points[(i + 1) % points.length]);
      path.quadraticBezierTo(points[i].dx, points[i].dy, next.dx, next.dy);
    }
    return path..close();
  }
  path.moveTo(points.first.dx, points.first.dy);
  for (var i = 1; i < points.length - 1; i++) {
    final next = mid(points[i], points[i + 1]);
    path.quadraticBezierTo(points[i].dx, points[i].dy, next.dx, next.dy);
  }
  path.lineTo(points.last.dx, points.last.dy);
  return path;
}

Path polygon(List<Offset> points) => Path()..addPolygon(points, true);

Offset polar(double angle, double radius) =>
    Offset(math.cos(angle), math.sin(angle)) * radius;

/// 털실을 감고 겹쳐 붙이는 도구. 부른 순서가 곧 수놓는 순서다.
class Yarn {
  Yarn(int seed) : random = math.Random(seed);

  final math.Random random;
  final stitches = <Stitch>[];

  /// 놓는 실의 색을 바꾸는 규칙. 색 조합을 고르면 그림 전체가 그 색 중심이 된다([paletteTone]).
  Color Function(Color)? tone;

  Color _tone(Color c) => tone?.call(c) ?? c;

  double between(double a, double b) => a + random.nextDouble() * (b - a);

  double jitter(double amount) => between(-amount, amount);

  T pick<T>(List<T> items) => items[random.nextInt(items.length)];

  /// [draw] 안에서 놓는 실을 [at] 으로 옮기고 [scale] 배 한다.
  void place(
    Offset at,
    double scale,
    void Function() draw, {
    bool flip = false,
    double rotate = 0,
  }) {
    final start = stitches.length;
    draw();
    for (var i = start; i < stitches.length; i++) {
      final stitch = stitches[i];
      stitches[i] = (canvas) {
        canvas
          ..save()
          ..translate(at.dx, at.dy)
          ..rotate(rotate)
          ..scale(flip ? -scale : scale, scale);
        stitch(canvas);
        canvas.restore();
      };
    }
  }

  /// 실 아래에 깔리는 바탕천 조각.
  void patch(Path shape, Color color, {bool shadow = false}) {
    color = _tone(color);
    stitches.add((canvas) {
      if (shadow) {
        canvas.drawPath(
          shape.shift(const Offset(2, 5)),
          Paint()
            ..color = const Color(0x332A1B16)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }
      canvas.drawPath(shape, Paint()..color = color);
    });
  }

  /// 꼰 털실 한 가닥: 그림자, 몸통, 꼬임 무늬, 빛.
  void cord(Path path, Color color, double width, {Path? within}) {
    color = _tone(color);
    final below = path.shift(Offset(width * 0.12, width * 0.22));
    final above = path.shift(Offset(-width * 0.08, -width * 0.17));
    final twist = _twist(path, width);
    stitches.add((canvas) {
      if (within != null) {
        canvas
          ..save()
          ..clipPath(within);
      }
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width
        ..color = const Color(0x3A2A1B16);
      canvas.drawPath(below, line);
      canvas.drawPath(path, line..color = color);
      canvas.drawRawPoints(
        PointMode.lines,
        twist,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width * 0.13
          ..color = darken(color, 0.42).withValues(alpha: 0.5),
      );
      canvas.drawPath(
        above,
        line
          ..strokeWidth = width * 0.2
          ..color = lighten(color, 0.55).withValues(alpha: 0.55),
      );
      if (within != null) canvas.restore();
    });
  }

  static Float32List _twist(Path path, double width) {
    final points = <double>[];
    for (final metric in path.computeMetrics()) {
      for (var d = width * 0.5; d < metric.length; d += width * 0.68) {
        final tangent = metric.getTangentForOffset(d);
        if (tangent == null) continue;
        final along = tangent.vector;
        final across = Offset(-along.dy, along.dx);
        final slant = (across * 0.36 + along * 0.24) * width;
        final a = tangent.position - slant;
        final b = tangent.position + slant;
        points.addAll([a.dx, a.dy, b.dx, b.dy]);
      }
    }
    return Float32List.fromList(points);
  }

  /// 도형 안을 [angle] 방향의 물결치는 실로 채운다.
  void fill(
    Path shape,
    List<Color> colors, {
    double width = 9,
    double angle = 0,
    double wave = 0,
    double waveLength = 140,
    double bend = 0,
    Color? edge,
    bool shadow = false,
  }) {
    final bounds = shape.getBounds();
    if (bounds.isEmpty) return;
    patch(shape, darken(colors.first, 0.14), shadow: shadow);
    final reach = bounds.size.bottomRight(Offset.zero).distance / 2 + width;
    final along = polar(angle, 1);
    final across = Offset(-along.dy, along.dx);
    final area = bounds.inflate(width);
    final phase = random.nextDouble() * math.pi * 2;
    final step = math.max(width * 2.2, 10.0);
    for (var v = -reach; v <= reach; v += width * 0.84) {
      final points = <Offset>[];
      for (var u = -reach; u <= reach + step; u += step) {
        final off =
            v +
            math.sin(u / waveLength * math.pi * 2 + phase + v * 0.012) * wave +
            bend * (u * u) / (reach * reach);
        final p = bounds.center + along * u + across * off;
        // 도형 근처를 지나는 구간만 남긴다.
        if (area.inflate(step).contains(p)) points.add(p);
      }
      if (points.length < 2) continue;
      cord(smooth(points), pick(colors), width, within: shape);
    }
    if (edge != null) cord(shape, edge, width * 0.75);
  }

  /// 윗선 [top] 을 따라 겹겹이 놓아 언덕처럼 채운다.
  void contour(
    Path shape,
    double Function(double x) top,
    List<Color> colors, {
    double width = 9,
    double ripple = 3,
  }) {
    final bounds = shape.getBounds();
    patch(shape, darken(colors.first, 0.12));
    var row = 0;
    for (var depth = width * 0.4; ; depth += width * 0.84) {
      final points = <Offset>[];
      var highest = double.infinity;
      for (var x = bounds.left - 20; x <= bounds.right + 20; x += 22) {
        final y =
            top(x) +
            depth +
            math.sin(x / 47 + row * 1.7) * ripple * math.min(1, row / 3);
        highest = math.min(highest, y);
        points.add(Offset(x, y));
      }
      if (highest > bounds.bottom) break;
      // 몇 줄마다 색을 바꿔 결이 보이게 한다.
      cord(
        smooth(points),
        colors[(row ~/ 2) % colors.length],
        width,
        within: shape,
      );
      row++;
    }
  }

  /// 가운데에서 바깥으로 돌돌 감은 실.
  void coil(
    Offset center,
    double radius,
    List<Color> colors, {
    double width = 8,
    double squash = 1,
    Path? within,
  }) {
    final start = random.nextDouble() * math.pi * 2;
    final direction = random.nextBool() ? 1.0 : -1.0;
    final gap = width * 0.86;
    var turn = 0;
    for (var r = width * 0.2; r < radius; r += gap) {
      final points = [
        for (var i = 0; i <= 22; i++)
          () {
            final t = i / 20;
            final p = polar(
              start + direction * t * math.pi * 2,
              math.min(radius, r + gap * t),
            );
            return center + Offset(p.dx, p.dy * squash);
          }(),
      ];
      cord(smooth(points), colors[turn % colors.length], width, within: within);
      turn++;
    }
  }

  /// [spine] 을 따라 여러 가닥을 나란히 놓는다. [half] 는 위치(0~1)별 절반 폭.
  void ribbon(
    Path spine,
    double Function(double t) half,
    List<Color> colors, {
    double width = 8,
  }) {
    final metric = spine.computeMetrics().first;
    final widest = [0.0, 0.5, 1.0].map(half).reduce(math.max);
    final lanes = math.max(1, (widest * 2 / (width * 0.86)).ceil());
    final samples = math.max(4, (metric.length / 18).round());
    for (var lane = 0; lane < lanes; lane++) {
      final side = lanes == 1 ? 0.0 : lane / (lanes - 1) * 2 - 1;
      final points = <Offset>[];
      for (var i = 0; i <= samples; i++) {
        final t = i / samples;
        final tangent = metric.getTangentForOffset(metric.length * t)!;
        final across = Offset(-tangent.vector.dy, tangent.vector.dx);
        points.add(tangent.position + across * (half(t) * side));
      }
      cord(smooth(points), colors[lane % colors.length], width);
    }
  }

  /// 작은 매듭.
  void knot(Offset center, double radius, Color color) {
    color = _tone(color);
    stitches.add((canvas) {
      canvas.drawCircle(
        center + Offset(radius * 0.2, radius * 0.35),
        radius,
        Paint()..color = const Color(0x3A2A1B16),
      );
      canvas.drawCircle(center, radius, Paint()..color = color);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius * 0.55),
        0.4,
        3.6,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * 0.2
          ..strokeCap = StrokeCap.round
          ..color = darken(color, 0.35).withValues(alpha: 0.55),
      );
      canvas.drawCircle(
        center - Offset(radius * 0.32, radius * 0.38),
        radius * 0.25,
        Paint()..color = lighten(color, 0.6).withValues(alpha: 0.7),
      );
    });
  }

  /// 돌돌 만 장미.
  void rosette(Offset center, double radius, Color color) {
    coil(
      center,
      radius,
      [darken(color, 0.18), color, lighten(color, 0.16), color],
      width: math.max(3.2, radius * 0.36),
      squash: 0.9,
    );
  }

  /// 뜨개 꽃.
  void flower(
    Offset center,
    double radius,
    Color petal,
    Color heart, {
    int petals = 5,
  }) {
    final turn = random.nextDouble() * math.pi;
    final thread = math.max(3.0, radius * 0.19);
    for (var i = 0; i < petals; i++) {
      final angle = turn + i / petals * math.pi * 2;
      final middle = center + polar(angle, radius * 0.56);
      Path loop(double size) => smooth([
        for (var k = 0; k < 8; k++)
          () {
            final a = k / 8 * math.pi * 2;
            final local = Offset(
              math.cos(a) * radius * 0.5 * size,
              math.sin(a) * radius * 0.42 * size,
            );
            return middle +
                Offset(
                  local.dx * math.cos(angle) - local.dy * math.sin(angle),
                  local.dx * math.sin(angle) + local.dy * math.cos(angle),
                );
          }(),
      ], closed: true);
      patch(loop(1), darken(petal, 0.15), shadow: true);
      cord(loop(0.92), petal, thread);
      cord(loop(0.5), lighten(petal, 0.18), thread);
    }
    coil(center, radius * 0.34, [
      heart,
      darken(heart, 0.2),
    ], width: math.max(2.6, radius * 0.14));
  }

  /// 잎. [base] 에서 [angle] 방향으로 뻗는다.
  void leaf(
    Offset base,
    double angle,
    double length,
    Color color, {
    double fat = 0.4,
  }) {
    final along = polar(angle, 1);
    final across = Offset(-along.dy, along.dx);
    Offset at(double t, double side) =>
        base + along * (length * t) + across * (length * side);
    final shape = Path()..moveTo(base.dx, base.dy);
    final tip = at(1, 0);
    final upper = at(0.45, fat);
    final lower = at(0.45, -fat);
    shape
      ..quadraticBezierTo(upper.dx, upper.dy, tip.dx, tip.dy)
      ..quadraticBezierTo(lower.dx, lower.dy, base.dx, base.dy)
      ..close();
    patch(shape, darken(color, 0.16), shadow: true);
    final thread = math.max(2.6, length * 0.11);
    for (final side in const [-0.72, -0.36, 0.36, 0.72]) {
      final control = at(0.48, fat * side * 1.1);
      cord(
        Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(control.dx, control.dy, tip.dx, tip.dy),
        side.abs() > 0.5 ? color : lighten(color, 0.14),
        thread,
        within: shape,
      );
    }
    cord(
      smooth([base, at(0.5, 0.02), at(0.92, 0)]),
      darken(color, 0.12),
      thread * 0.7,
    );
  }
}
