import 'package:flutter/foundation.dart';

import 'keyboard_inset_stub.dart'
    if (dart.library.js_interop) 'keyboard_inset_web.dart';

/// 휴대폰 브라우저에서 화면 키보드가 가린 아래쪽 높이(논리 픽셀).
///
/// iOS Safari·Android Chrome 은 키보드가 올라와도 앱 화면 크기를 줄이지 않고 보이는 영역
/// (visualViewport)만 줄인다. 그래서 Flutter 의 `viewInsets` 가 0 이고 입력줄이 키보드 뒤에 숨는다.
/// 웹에서는 보이는 영역을 지켜보고, 앱(Android·iOS 빌드)과 데스크톱에서는 늘 0 이다.
abstract final class KeyboardInset {
  static ValueListenable<double> get value => keyboardInsetListenable;
}
