import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

/// 기기 안의 데이터로 Blob 을 만들어 `<a download>` 로 내려받는다.
/// 파일은 브라우저 밖으로(서버로) 나가지 않는다.
Future<bool> saveWithPlatform(
  Uint8List bytes,
  String fileName,
  String mimeType,
) async {
  try {
    final blob = (globalContext['Blob'] as JSFunction)
        .callAsConstructor<JSObject>(
          [bytes.toJS].toJS,
          {'type': mimeType}.jsify(),
        );
    final url = globalContext['URL'] as JSObject;
    final href = url.callMethod<JSString>('createObjectURL'.toJS, blob);
    final document = globalContext['document'] as JSObject;
    final link = document.callMethod<JSObject>('createElement'.toJS, 'a'.toJS);
    link['href'] = href;
    link['download'] = fileName.toJS;
    link['rel'] = 'noopener'.toJS;
    final body = document['body'] as JSObject;
    body.callMethod<JSAny?>('appendChild'.toJS, link);
    link.callMethod<JSAny?>('click'.toJS);
    link.callMethod<JSAny?>('remove'.toJS);
    // 다운로드가 시작될 시간을 둔 뒤 주소를 거둔다.
    Future<void>.delayed(const Duration(seconds: 30), () {
      url.callMethod<JSAny?>('revokeObjectURL'.toJS, href);
    });
    return true;
  } catch (e) {
    debugPrint('그림을 내려받지 못했어요: $e');
    return false;
  }
}
