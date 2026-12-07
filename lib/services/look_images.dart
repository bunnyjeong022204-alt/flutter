import 'dart:typed_data';

import 'look_images_stub.dart'
    if (dart.library.js_interop) 'look_images_web.dart';

/// 설정에서 올린 겉모습 사진(대화창 배경, 메인 캐릭터, 다이어리 커버)을 두는 곳.
///
/// 웹에서는 브라우저의 IndexedDB 에 둔다. 사진은 기록용 저장소(localStorage, 수 MB 한도)보다
/// 크기 때문이다. 서버나 AI 로는 보내지 않는다. 암호화하지 않는다.
abstract interface class LookImageStore {
  /// 저장된 사진 전부. 열지 못하면 빈 묶음.
  Future<Map<String, Uint8List>> readAll();

  /// [bytes] 가 null 이면 그 자리의 사진을 지운다. 저장하지 못하면 false.
  Future<bool> write(String key, Uint8List? bytes);
}

/// 이 기기에서 쓸 사진 저장소. 웹이 아니면(시험 등) 메모리에만 둔다.
LookImageStore openLookImages() => platformLookImages();

/// 메모리에만 두는 저장소. 시험과 저장소를 열지 못했을 때 쓴다.
class MemoryLookImages implements LookImageStore {
  final images = <String, Uint8List>{};

  @override
  Future<Map<String, Uint8List>> readAll() async => {...images};

  @override
  Future<bool> write(String key, Uint8List? bytes) async {
    if (bytes == null) {
      images.remove(key);
    } else {
      images[key] = bytes;
    }
    return true;
  }
}
