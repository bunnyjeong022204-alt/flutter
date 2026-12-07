import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// `window.dataLayer.push({event, ...params})`. GTM 이 없으면(막혔거나 아직 안 떴으면) 조용히 넘어간다.
void pushWithPlatform(String event, Map<String, String> params) {
  try {
    final layer = globalContext['dataLayer'];
    if (layer == null || !layer.isA<JSArray>()) return;
    (layer as JSObject).callMethod<JSAny?>(
      'push'.toJS,
      {'event': event, ...params}.jsify(),
    );
  } catch (_) {
    // 통계 때문에 앱이 멈추면 안 된다.
  }
}
