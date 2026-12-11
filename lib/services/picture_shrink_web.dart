import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

/// 브라우저의 createImageBitmap 과 OffscreenCanvas 로 줄여 JPEG 로 다시 굽는다.
Future<Uint8List> platformShrinkPicture(Uint8List bytes, int side) async {
  JSObject? bitmap;
  try {
    final blob = (globalContext['Blob'] as JSFunction)
        .callAsConstructor<JSObject>([bytes.toJS].toJS);
    bitmap = await globalContext
        .callMethod<JSPromise<JSObject>>('createImageBitmap'.toJS, blob)
        .toDart;
    final width = (bitmap['width'] as JSNumber).toDartInt;
    final height = (bitmap['height'] as JSNumber).toDartInt;
    final longest = width > height ? width : height;
    if (longest <= side || longest == 0) return bytes;
    final w = (width * side / longest).round();
    final h = (height * side / longest).round();
    final canvas = (globalContext['OffscreenCanvas'] as JSFunction)
        .callAsConstructor<JSObject>(w.toJS, h.toJS);
    final context = canvas.callMethod<JSObject>('getContext'.toJS, '2d'.toJS);
    context['imageSmoothingQuality'] = 'high'.toJS;
    context.callMethodVarArgs('drawImage'.toJS, [
      bitmap,
      0.toJS,
      0.toJS,
      w.toJS,
      h.toJS,
    ]);
    final jpeg = await canvas
        .callMethod<JSPromise<JSObject>>(
          'convertToBlob'.toJS,
          {'type': 'image/jpeg', 'quality': 0.88}.jsify(),
        )
        .toDart;
    final buffer = await jpeg
        .callMethod<JSPromise<JSArrayBuffer>>('arrayBuffer'.toJS)
        .toDart;
    final out = buffer.toDart.asUint8List();
    return out.isEmpty ? bytes : out;
  } catch (e) {
    debugPrint('그림을 줄이지 못해 받은 그대로 저장해요: $e');
    return bytes;
  } finally {
    bitmap?.callMethod<JSAny?>('close'.toJS);
  }
}
