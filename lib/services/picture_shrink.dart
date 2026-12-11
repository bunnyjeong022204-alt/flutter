import 'dart:typed_data';

import 'picture_shrink_stub.dart'
    if (dart.library.js_interop) 'picture_shrink_web.dart';

/// AI 그림을 긴 변 [side] 픽셀 안의 JPEG 로 줄인다(2026-12-11 사용자 결정: 512×512).
/// 그림 서비스에 크기 설정이 없어, 브라우저에 저장하기 전에 이 기기에서 줄인다.
/// 줄이지 못하면 받은 그림을 그대로 돌려준다.
Future<Uint8List> shrinkPicture(Uint8List bytes, {int side = 512}) =>
    platformShrinkPicture(bytes, side);
