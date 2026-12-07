import 'dart:ui';

/// 사용자가 설정에서 고르는 앱의 겉모습: 다이어리 커버, 대화창 배경, 캐릭터.
/// 고른 값은 이 브라우저에 저장한다([Library.setLook]). 글·그림 같은 기록은 바뀌지 않는다.

/// 다이어리 커버. 실물 다이어리 사진(앱에 이미 있는 두 장)을 쓴다.
enum BookKind {
  diary(
    'leather',
    '갈색 가죽',
    Color(0xFF6A4330),
    Color(0xFF4A2D20),
    'assets/books/diary_leather.webp',
    653 / 728,
  ),
  heartLock(
    'heart',
    '분홍 하트 자물쇠',
    Color(0xFFCB3E86),
    Color(0xFF9C2A63),
    'assets/books/diary_heart_lock.webp',
    423 / 447,
  );

  const BookKind(
    this.key,
    this.title,
    this.cloth,
    this.spine,
    this.photo,
    this.photoAspect,
  );

  /// 저장할 때 쓰는 이름.
  final String key;

  /// 설정에 보이는 커버 이름.
  final String title;

  /// 표지 사진의 가죽 색과 책등 색. 책을 펼치는 장면에 쓴다.
  final Color cloth;
  final Color spine;

  /// 배경을 지운 표지 사진과 그 가로세로 비율.
  final String photo;
  final double photoAspect;

  /// 저장된 이름의 커버. 모르는 이름이면 기본(갈색 가죽).
  static BookKind fromKey(Object? key) =>
      values.firstWhere((v) => v.key == key, orElse: () => diary);
}

/// 대화창(과 오프닝의 대문 너머) 하늘. 위에서 아래로 칠하는 네 가지 색.
enum ChatSky {
  evening('evening', '안개 낀 저녁', [
    Color(0xFF6F7896),
    Color(0xFF8C93AB),
    Color(0xFFB3B6C1),
    Color(0xFFC6C3C1),
  ]),
  dawn('dawn', '분홍 새벽', [
    Color(0xFF8A7393),
    Color(0xFFAD8FA6),
    Color(0xFFD1B3B5),
    Color(0xFFE0CBC0),
  ]),
  night('night', '깊은 밤', [
    Color(0xFF262B45),
    Color(0xFF353B5A),
    Color(0xFF4E5270),
    Color(0xFF686A7E),
  ]);

  const ChatSky(this.key, this.label, this.colors);

  final String key;
  final String label;
  final List<Color> colors;

  static ChatSky fromKey(Object? key) =>
      values.firstWhere((v) => v.key == key, orElse: () => evening);
}

/// 언덕 위에 서서 이야기를 듣는 캐릭터. 기본은 사용자가 준 그림, 나머지는 털실로 그린다.
/// 털실 사람은 메인 캐릭터에서 뺐다(2026-12-07 사용자 요청). 예전에 고른 'person' 은
/// 기본(책 든 소녀)으로 읽는다. 그림 속 털실 사람은 그대로다.
enum Companion {
  girl('girl', '책 든 소녀'),
  rabbit('rabbit', '털실 토끼'),
  cat('cat', '털실 고양이');

  const Companion(this.key, this.label);

  final String key;
  final String label;

  static Companion fromKey(Object? key) =>
      values.firstWhere((v) => v.key == key, orElse: () => girl);
}

/// 설정에서 사진을 올려 바꿀 수 있는 자리(2026-12-07 사용자 요청). 올린 사진은 이 브라우저의
/// IndexedDB 에만 저장하고 밖으로 보내지 않는다. 사진을 빼면 고른 기본 모양으로 돌아간다.
enum LookSlot {
  sky('sky', '대화창 배경', 1600),
  companion('companion', '메인 캐릭터', 1000),
  cover('cover', '다이어리 커버', 1200);

  const LookSlot(this.key, this.label, this.maxSide);

  /// 브라우저 저장소의 이름.
  final String key;
  final String label;

  /// 올릴 때 긴 변을 이 픽셀 안으로 줄인다.
  final int maxSide;

  static LookSlot? fromKey(Object? key) {
    for (final slot in values) {
      if (slot.key == key) return slot;
    }
    return null;
  }
}
