import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 전화기 세 겹(코드·몸체·수화기)의 움직임.
/// backend/web/index.html 의 계산을 값까지 그대로 옮긴 것이다.
/// 좌표는 1260×1010 원본 레이어 기준이고 몸체는 움직이지 않는다.
abstract final class PhoneRig {
  static const canvas = Size(1260, 1010);

  /// 수화기 회전축.
  static const pivot = Offset(408, 306);

  /// 코드가 수화기에 붙는 점과, 움직이지 않는 아래쪽 점.
  static const attach = Offset(94, 577);
  static const bottom = Offset(162, 770);

  /// 거치대에 놓인 자세. 들어 올린 자세는 원본 이미지 그대로(변환 없음)다.
  static const restDegrees = 42.0;
  static const restShift = Offset(400, 34);

  /// 들어 올리면서 위로 그리는 호의 높이.
  static const liftArc = 70.0;

  static const pickDuration = Duration(milliseconds: 760);

  /// easeOutBack
  static double ease(double t) {
    const c1 = 1.35;
    const c3 = c1 + 1;
    return 1 + c3 * math.pow(t - 1, 3) + c1 * math.pow(t - 1, 2);
  }

  /// 띠링(0.45s) · 쉼(0.2s) · 띠링(0.45s) · 긴 쉼(1.6s)
  static ({double degrees, double dy}) ringOffset(double seconds) {
    final cycle = seconds % 2.7;
    var strength = 0.0;
    if (cycle < 0.45) {
      strength = math.sin(math.pi * cycle / 0.45);
    } else if (cycle > 0.65 && cycle < 1.1) {
      strength = math.sin(math.pi * (cycle - 0.65) / 0.45);
    }
    final buzz = math.sin(seconds * 2 * math.pi * 14);
    return (degrees: strength * 1.1 * buzz, dy: -strength * 5 * buzz.abs());
  }

  /// [pick] 은 0(놓임)에서 1(들림)까지의 진행도.
  /// [ringSeconds] 를 주면 놓여 있는 동안 벨 진동을 더한다.
  /// [scale] 은 화면에 그린 폭 / 1260.
  static ({Matrix4 handset, Matrix4 cord}) pose({
    required double pick,
    required double scale,
    double? ringSeconds,
  }) {
    final progress = pick.clamp(0.0, 1.0);
    final remain = 1 - ease(progress);
    var degrees = restDegrees * remain;
    final dx = restShift.dx * remain;
    var dy = restShift.dy * remain - math.sin(math.pi * progress) * liftArc;
    if (progress == 0 && ringSeconds != null) {
      final ring = ringOffset(ringSeconds);
      degrees += ring.degrees;
      dy += ring.dy;
    }

    final angle = degrees * math.pi / 180;
    final c = math.cos(angle);
    final s = math.sin(angle);
    final ex = pivot.dx + dx - (c * pivot.dx - s * pivot.dy);
    final ey = pivot.dy + dy - (s * pivot.dx + c * pivot.dy);
    final handset = _affine(c, s, -s, c, ex * scale, ey * scale);

    // 코드: 아래 점은 고정하고, 붙는 점이 수화기를 따라가도록 축 방향으로 늘린다.
    final moved = Offset(
      c * attach.dx - s * attach.dy + ex,
      s * attach.dx + c * attach.dy + ey,
    );
    final from = attach - bottom;
    final to = moved - bottom;
    final a0 = from.direction;
    final a1 = to.direction;
    final stretch = to.distance / from.distance;
    final c0 = math.cos(a0);
    final s0 = math.sin(a0);
    final c1 = math.cos(a1);
    final s1 = math.sin(a1);
    // M = R(a1) · diag(stretch, 1) · R(-a0)
    final m11 = c1 * stretch * c0 + s1 * s0;
    final m12 = c1 * stretch * s0 - s1 * c0;
    final m21 = s1 * stretch * c0 - c1 * s0;
    final m22 = s1 * stretch * s0 + c1 * c0;
    final fx = bottom.dx - (m11 * bottom.dx + m12 * bottom.dy);
    final fy = bottom.dy - (m21 * bottom.dx + m22 * bottom.dy);
    final cord = _affine(m11, m21, m12, m22, fx * scale, fy * scale);

    return (handset: handset, cord: cord);
  }

  /// CSS 의 matrix(a, b, c, d, e, f) 와 같은 2차원 변환.
  static Matrix4 _affine(
    double a,
    double b,
    double c,
    double d,
    double e,
    double f,
  ) => Matrix4(a, b, 0, 0, c, d, 0, 0, 0, 0, 1, 0, e, f, 0, 1);
}
