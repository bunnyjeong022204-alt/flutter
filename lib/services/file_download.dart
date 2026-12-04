import 'dart:typed_data';

import 'file_download_stub.dart'
    if (dart.library.js_interop) 'file_download_web.dart';

/// 만든 파일을 브라우저 다운로드로 이 기기에 저장한다. 서버로 보내지 않는다.
/// 다운로드를 시작하지 못하면 false.
typedef SaveFile = Future<bool> Function(
  Uint8List bytes,
  String fileName,
  String mimeType,
);

abstract final class FileDownload {
  /// 시험에서는 가짜로 바꾼다.
  static SaveFile save = saveWithPlatform;
}
