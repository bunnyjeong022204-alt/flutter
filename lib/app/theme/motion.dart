import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/widgets.dart';

/// 움직임 원칙
/// - 스티커처럼: 살짝 기울며 붙는다
/// - 다이얼처럼: 돌아갔다 감기는 반동이 있다
/// - 클립처럼: "딸깍" 하고 짧게 고정된다
abstract final class NCMotion {
  static const sticker = Duration(milliseconds: 180);
  static const clip = Duration(milliseconds: 220);
  static const stitch = Duration(milliseconds: 280);
  static const dial = Duration(milliseconds: 420);
  static const screen = Duration(milliseconds: 580);

  /// 수화기 들기
  static const pickUp = Duration(milliseconds: 760);

  /// 수화기를 든 뒤 채팅 화면으로 넘어가기까지
  static const pickUpToChat = Duration(milliseconds: 1050);

  static const Curve stickerCurve = Curves.easeOutCubic;
  static const Curve clipCurve = Cubic(0.2, 0.86, 0.22, 1);
  static const Curve dialReturn = Curves.elasticOut;
  static const Curve pickUpCurve = Curves.easeOutBack;
  static const Curve screenCurve = Cubic(0.2, 0.8, 0.2, 1);
}

/// 전화기 레이어(몸체·수화기·코드)를 움직이는 계산.
///
/// 좌표는 모두 1260×1010 레이어 캔버스 픽셀 기준. 화면에 그릴 때는
/// `scale = 표시 너비 / 1260` 을 넘기면 이동량만 그 비율로 줄어든다.
/// 웹 미리보기(preview/index.html)와 같은 값이다.
abstract final class NCPhoneRig {
  static const canvas = Size(1260, 1010);

  /// 수화기 회전 중심
  static const pivot = Offset(408, 306);

  /// 받침에 놓였을 때(울리는 중): 시계 방향 42° 회전 + (400, 34) 이동.
  /// 들었을 때는 변환 없음(원본 사진 그대로).
  static const restAngleDeg = 42.0;
  static const restOffset = Offset(400, 34);

  /// 들어 올릴 때 위로 그리는 호의 높이
  static const liftArc = 70.0;

  /// 코드가 수화기에 붙는 점 / 바닥 쪽 고정점
  static const cordTop = Offset(94, 577);
  static const cordBottom = Offset(162, 770);

  /// 띠링(0.45s) · 쉼(0.2s) · 띠링(0.45s) · 긴 쉼(1.6s), 14Hz 떨림
  static const ringCycle = 2.7;
  static const ringBuzzHz = 14.0;
  static const ringMaxAngleDeg = 1.1;
  static const ringMaxLift = 5.0;

  /// [t]초에서의 울림 흔들림 (각도°, 위로 뜨는 양).
  static ({double angleDeg, double dy}) ring(double t) {
    final cyc = t % ringCycle;
    var on = 0.0;
    if (cyc < .45) {
      on = math.sin(math.pi * cyc / .45);
    } else if (cyc > .65 && cyc < 1.1) {
      on = math.sin(math.pi * (cyc - .65) / .45);
    }
    final buzz = math.sin(t * 2 * math.pi * ringBuzzHz);
    return (angleDeg: on * ringMaxAngleDeg * buzz, dy: -on * ringMaxLift * buzz.abs());
  }

  /// [pick]: 0 = 받침 위, 1 = 들린 상태. [ringT]가 있으면 울림 흔들림을 더한다.
  /// 반환값은 캔버스 픽셀 기준 2D 변환 (선형부 + 이동).
  static NCAffine handset(double pick, {double? ringT}) {
    final p = pick.clamp(0.0, 1.0);
    final e = NCMotion.pickUpCurve.transform(p);
    final inv = 1 - e;
    var ang = restAngleDeg * inv;
    var tx = restOffset.dx * inv;
    var ty = restOffset.dy * inv - math.sin(math.pi * p) * liftArc;
    if (ringT != null && p == 0) {
      final r = ring(ringT);
      ang += r.angleDeg;
      ty += r.dy;
    }
    final a = ang * math.pi / 180;
    final c = math.cos(a), s = math.sin(a);
    final ex = pivot.dx + tx - (c * pivot.dx - s * pivot.dy);
    final ey = pivot.dy + ty - (s * pivot.dx + c * pivot.dy);
    return NCAffine(c, -s, s, c, ex, ey);
  }

  /// 수화기 변환에 맞춰 코드 윗부분을 늘인다. 바닥 고정점은 움직이지 않는다.
  static NCAffine cord(NCAffine handset) {
    final top = handset.apply(cordTop);
    final b = cordBottom;
    final v0 = cordTop - b, v1 = top - b;
    final a0 = math.atan2(v0.dy, v0.dx), a1 = math.atan2(v1.dy, v1.dx);
    final sc = v1.distance / v0.distance;
    final c0 = math.cos(a0), s0 = math.sin(a0), c1 = math.cos(a1), s1 = math.sin(a1);
    // M = R(a1) · diag(sc, 1) · R(-a0)
    final m11 = c1 * sc * c0 + s1 * s0;
    final m12 = c1 * sc * s0 - s1 * c0;
    final m21 = s1 * sc * c0 - c1 * s0;
    final m22 = s1 * sc * s0 + c1 * c0;
    return NCAffine(m11, m12, m21, m22, b.dx - (m11 * b.dx + m12 * b.dy), b.dy - (m21 * b.dx + m22 * b.dy));
  }
}

/// x' = m11·x + m12·y + tx,  y' = m21·x + m22·y + ty
class NCAffine {
  const NCAffine(this.m11, this.m12, this.m21, this.m22, this.tx, this.ty);

  final double m11, m12, m21, m22, tx, ty;

  Offset apply(Offset p) => Offset(m11 * p.dx + m12 * p.dy + tx, m21 * p.dx + m22 * p.dy + ty);

  /// [Transform] 위젯용 행렬. [scale] = 표시 너비 / 캔버스 너비. alignment는 topLeft로.
  Matrix4 toMatrix4(double scale) => Matrix4(
        m11, m21, 0, 0, //
        m12, m22, 0, 0, //
        0, 0, 1, 0, //
        tx * scale, ty * scale, 0, 1,
      );
}
