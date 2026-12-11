import 'dart:typed_data';

/// 이 브라우저에 저장한 AI 그림을 화면이 바로 꺼내 쓰도록 들고 있는 곳.
/// [Library] 가 그림 저장소(IndexedDB)에서 읽거나 새로 저장할 때 채우고, 지울 때 뺀다.
/// 그림을 그리는 곳(털실 그림 칸, 내려받기)은 기록의 [StoryPage.imageId] 로 여기서 찾는다.
abstract final class PagePictures {
  static final _bytes = <String, Uint8List>{};

  static Uint8List? of(String? id) => id == null ? null : _bytes[id];

  static Iterable<String> get ids => _bytes.keys.toList();

  static void put(String id, Uint8List bytes) => _bytes[id] = bytes;

  static void remove(String id) => _bytes.remove(id);

  /// 시험에서 앞의 상태를 비운다.
  static void clear() => _bytes.clear();
}
