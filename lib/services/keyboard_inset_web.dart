import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

/// window.visualViewport 가 줄어든 만큼(키보드 높이)을 알린다. 지원하지 않는 브라우저면 0.
final ValueListenable<double> keyboardInsetListenable = _watch();

ValueNotifier<double> _watch() {
  final inset = ValueNotifier<double>(0);
  try {
    final raw = globalContext['visualViewport'];
    if (raw.isUndefinedOrNull) return inset;
    final viewport = raw as JSObject;
    void update() {
      final inner = (globalContext['innerHeight'] as JSNumber).toDartDouble;
      final height = (viewport['height'] as JSNumber).toDartDouble;
      final top = (viewport['offsetTop'] as JSNumber).toDartDouble;
      final hidden = inner - height - top;
      // 주소창이 줄었다 늘었다 하는 작은 차이는 무시한다.
      inset.value = hidden > 60 ? hidden : 0;
    }

    final listener = ((JSAny? _) => update()).toJS;
    viewport.callMethod<JSAny?>(
      'addEventListener'.toJS,
      'resize'.toJS,
      listener,
    );
    viewport.callMethod<JSAny?>(
      'addEventListener'.toJS,
      'scroll'.toJS,
      listener,
    );
    update();
  } catch (e) {
    debugPrint('화면 키보드 높이를 읽지 못했어요: $e');
  }
  return inset;
}
