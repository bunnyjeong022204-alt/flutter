import 'package:flutter/widgets.dart';

import '../app/theme/theme.dart';

/// 실사 전화기 (몸체 고정 + 수화기 + 늘어나는 코드). 애니메이션 없이 한 장면만 그린다.
/// [pick] 0 = 받침 위, 1 = 들린 상태. [ringT]를 주면 그 시각의 울림 흔들림을 더한다.
/// 실제 받기 애니메이션은 Phase 3에서 AnimationController로 이 위젯을 구동한다.
class NCPhoneLayers extends StatelessWidget {
  const NCPhoneLayers({super.key, this.pick = 0, this.ringT});

  final double pick;
  final double? ringT;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: NCPhoneRig.canvas.width / NCPhoneRig.canvas.height,
      child: LayoutBuilder(builder: (context, c) {
        final k = c.maxWidth / NCPhoneRig.canvas.width;
        final hand = NCPhoneRig.handset(pick, ringT: ringT);
        final cord = NCPhoneRig.cord(hand);
        Widget layer(String asset, Matrix4? m) {
          final img = Image.asset(asset, width: c.maxWidth, fit: BoxFit.fitWidth, filterQuality: FilterQuality.medium);
          return Positioned(
            left: 0,
            top: 0,
            width: c.maxWidth,
            child: m == null ? img : Transform(transform: m, alignment: Alignment.topLeft, child: img),
          );
        }

        return Stack(clipBehavior: Clip.none, children: [
          layer(NCAssets.phoneCord, cord.toMatrix4(k)),
          layer(NCAssets.phoneBody, null),
          layer(NCAssets.phoneHandset, hand.toMatrix4(k)),
        ]);
      }),
    );
  }
}
