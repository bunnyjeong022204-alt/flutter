import 'dart:typed_data';

/// 웹이 아니면(시험 등) 줄이지 않는다.
Future<Uint8List> platformShrinkPicture(Uint8List bytes, int side) async =>
    bytes;
