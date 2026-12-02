import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/features/intro/phone_receiver_animation.dart';

void main() {
  Offset apply(Matrix4 m, Offset p) => MatrixUtils.transformPoint(m, p);

  Matcher near(Offset expected) => isA<Offset>().having(
    (o) => (o - expected).distance,
    '거리',
    lessThan(1e-3),
  );

  test('다 들어 올리면 원본 사진과 같은 자세다', () {
    final pose = PhoneRig.pose(pick: 1, scale: 0.3);
    for (final p in const [Offset.zero, Offset(100, 200), Offset(378, 303)]) {
      expect(apply(pose.handset, p), near(p));
      expect(apply(pose.cord, p), near(p));
    }
  });

  test('놓인 자세에서 회전축은 정해진 만큼만 옮겨진다', () {
    final pose = PhoneRig.pose(pick: 0, scale: 1);
    expect(
      apply(pose.handset, PhoneRig.pivot),
      near(PhoneRig.pivot + PhoneRig.restShift),
    );
  });

  test('코드는 아래가 고정되고 위는 수화기를 따라간다', () {
    for (final pick in [0.0, 0.25, 0.5, 0.8, 1.0]) {
      final pose = PhoneRig.pose(pick: pick, scale: 0.5);
      // 변환은 화면 좌표(원본 × scale)에 적용된다.
      expect(
        apply(pose.cord, PhoneRig.bottom * 0.5),
        near(PhoneRig.bottom * 0.5),
      );
      expect(
        apply(pose.cord, PhoneRig.attach * 0.5),
        near(apply(pose.handset, PhoneRig.attach * 0.5)),
      );
    }
  });

  test('벨은 두 번 울린 뒤 쉬고, 들고 있을 때는 울리지 않는다', () {
    expect(PhoneRig.ringOffset(0.55).degrees, 0);
    expect(PhoneRig.ringOffset(2).dy, 0);
    expect(PhoneRig.ringOffset(0.2).degrees.abs(), greaterThan(0));
    expect(PhoneRig.ringOffset(0.2).degrees.abs(), lessThanOrEqualTo(1.1));

    final still = PhoneRig.pose(pick: 0.5, scale: 1);
    final ringing = PhoneRig.pose(pick: 0.5, scale: 1, ringSeconds: 0.2);
    expect(ringing.handset, still.handset);
  });
}
