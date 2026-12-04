import 'dart:typed_data';

/// 브라우저가 아닌 곳에서는 내려받을 수 없다.
Future<bool> saveWithPlatform(
  Uint8List bytes,
  String fileName,
  String mimeType,
) async => false;
