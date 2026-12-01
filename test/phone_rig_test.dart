import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/app/theme/motion.dart';

void main() {
  test('들었을 때(pick=1)는 원본 사진 그대로 — 변환 없음', () {
    final h = NCPhoneRig.handset(1);
    expect(h.apply(const Offset(100, 200)).dx, closeTo(100, 1e-6));
    expect(h.apply(const Offset(100, 200)).dy, closeTo(200, 1e-6));
  });

  test('받침 위(pick=0)는 회전 중심이 restOffset만큼 이동', () {
    final h = NCPhoneRig.handset(0);
    final p = h.apply(NCPhoneRig.pivot);
    expect(p.dx, closeTo(NCPhoneRig.pivot.dx + NCPhoneRig.restOffset.dx, 1e-6));
    expect(p.dy, closeTo(NCPhoneRig.pivot.dy + NCPhoneRig.restOffset.dy, 1e-6));
  });

  test('코드: 바닥점은 고정, 윗점은 수화기 연결부를 따라간다', () {
    for (final pick in [0.0, .3, .7, 1.0]) {
      final h = NCPhoneRig.handset(pick);
      final c = NCPhoneRig.cord(h);
      final b = c.apply(NCPhoneRig.cordBottom);
      expect((b - NCPhoneRig.cordBottom).distance, lessThan(1e-6));
      expect((c.apply(NCPhoneRig.cordTop) - h.apply(NCPhoneRig.cordTop)).distance, lessThan(1e-6));
    }
  });

  test('울림은 쉬는 구간에서 0', () {
    final r = NCPhoneRig.ring(2.0);
    expect(r.angleDeg, 0);
    expect(r.dy.abs(), lessThan(1e-9));
    expect(NCPhoneRig.ring(0.2).angleDeg.abs(), lessThanOrEqualTo(NCPhoneRig.ringMaxAngleDeg));
  });
}
