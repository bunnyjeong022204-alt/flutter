/// 다이어리 한 권(2026-12-10 사용자 요청: 여러 다이어리 지원 1단계).
///
/// [id] 는 저장용 내부 식별자라 이름을 바꿔도 그대로다. [name] 은 사용자에게 보여 주는 이름이고
/// 식별자로 쓰지 않는다. 비어 있으면 화면은 기본 이름을 보여 준다.
/// [chapter] 는 이 다이어리의 챕터 정보(시작일·완성 기준·보관한 권 등)를 예전 `garden.volume.v1`
/// 과 같은 모양 그대로 담는다. 해석은 [Library] 가 한다.
class Diary {
  const Diary({required this.id, this.name = '', this.chapter = const {}});

  /// 기존 기록을 담는 기본 다이어리의 고정 ID. 마이그레이션을 몇 번 다시 해도 같은 다이어리를 가리킨다.
  static const defaultId = 'diary_default';

  /// 읽을 수 없는 항목이면 null.
  static Diary? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String || id.isEmpty) return null;
    final name = json['name'];
    final chapter = json['chapter'];
    return Diary(
      id: id,
      name: name is String ? name : '',
      chapter: chapter is Map ? chapter.cast<String, Object?>() : const {},
    );
  }

  final String id;
  final String name;
  final Map<String, Object?> chapter;

  Diary copyWith({String? name, Map<String, Object?>? chapter}) =>
      Diary(id: id, name: name ?? this.name, chapter: chapter ?? this.chapter);

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (chapter.isNotEmpty) 'chapter': chapter,
  };
}
