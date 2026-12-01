import 'package:flutter/painting.dart';

import 'colors.dart';

abstract final class NCSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;

  /// 채팅 메시지 사이 간격
  static const messageGap = 17.0;
}

/// 종이는 거의 각지게. 둥근 모서리는 버튼(다이얼, 스피커)에만.
abstract final class NCRadius {
  static const paper = 2.0;
  static const slip = 8.0;
  static const button = 3.0;
  static const pill = 999.0;
}

/// 종이가 바닥에 놓인 듯한 그림자. 넓고 흐린 그림자 + 바로 아래 접촉 그림자 2겹.
abstract final class NCShadows {
  static const paper = [
    BoxShadow(color: NCColors.shadowSoft, offset: Offset(0, 7), blurRadius: 12),
    BoxShadow(color: NCColors.shadowContact, offset: Offset(0, 1), blurRadius: 2),
  ];
  static const lifted = [
    BoxShadow(color: Color(0x2639302F), offset: Offset(0, 18), blurRadius: 22),
    BoxShadow(color: Color(0x2039302F), offset: Offset(0, 3), blurRadius: 5),
  ];
  static const button = [
    BoxShadow(color: Color(0x0B000000), offset: Offset(0, 3), blurRadius: 10),
  ];
}

/// 쪽지를 살짝 비뚤게 놓는 각도(라디안). 완벽하게 정렬하지 않는다.
abstract final class NCTilt {
  static const bot = -0.0061; // 약 -0.35°
  static const user = 0.0096; // 약 +0.55°
  static const composer = -0.0035; // 약 -0.2°
  static const card = -0.021; // 약 -1.2°
}
