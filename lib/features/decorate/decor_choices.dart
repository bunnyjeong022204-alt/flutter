/// 다시 그리기 꾸미기 패널에서 고른 조건. 서버(backend/decor.py)와 같은 값을 쓴다.
///
/// 그림은 장면 정보로 수놓는 실뜨기라서, 서버가 고른 장소와 요소를 있는 도안으로 옮긴다.
/// 분위기·색감·자유 요청은 장면을 고를 때 참고 조건으로만 쓰인다.
class DecorChoices {
  const DecorChoices({
    this.event = '',
    this.place = defaultPlace,
    this.mood,
    this.palette,
    this.extras = const [],
    this.wish = '',
    this.dreamy = false,
  });

  /// 기본 제안: 일기에서 가장 중요한 사건을, 도시의 일상 배경에서.
  static const defaultPlace = 'city';
  static const maxText = 200;

  static const moods = [
    (value: 'cozy', label: '포근한'),
    (value: 'bright', label: '밝은'),
    (value: 'mysterious', label: '신비로운'),
    (value: 'calm', label: '차분한'),
  ];

  /// 그림 테마의 분위기(2026-12-07 사용자 요청). 그림에 직접 칠하지 않고 참고 조건으로만 간다.
  static const themeMoods = [
    (value: 'calm', label: '차분'),
    (value: 'warm', label: '따뜻'),
    (value: 'minimal', label: '미니멀'),
    (value: 'chic', label: '시크'),
    (value: 'romantic', label: '로맨틱'),
  ];

  /// 고를 수 있는 분위기 전부(다시 그리기 패널 + 그림 테마).
  static final allMoods = [
    ...moods,
    for (final m in themeMoods)
      if (!moods.any((o) => o.value == m.value)) m,
  ];

  static const places = [
    (value: 'city', label: '도시 일상'),
    (value: 'flowers', label: '꽃밭'),
    (value: 'rainy_garden', label: '비 오는 정원'),
    (value: 'forest', label: '숲속'),
    (value: 'night_sky', label: '밤하늘'),
  ];

  /// 그림 테마의 배경: 그림 코드(scene_composer.dart)에 실제로 그려지는 배경 전부.
  /// 꽃밭·비 오는 정원은 뺀다(2026-12-07 사용자 요청). 서버(backend/decor.py)의 PLACES 와 같은 값이다.
  static const themePlaces = [
    (value: 'city', label: '도시 일상'),
    (value: 'street', label: '거리'),
    (value: 'cafe', label: '카페'),
    (value: 'restaurant', label: '식당'),
    (value: 'school', label: '강의실'),
    (value: 'office', label: '회사'),
    (value: 'studio', label: '연습실'),
    (value: 'room', label: '내 방'),
    (value: 'park', label: '공원'),
    (value: 'forest', label: '숲속'),
    (value: 'sea', label: '바다'),
    (value: 'bus', label: '버스 안'),
    (value: 'subway', label: '지하철 안'),
    (value: 'night_sky', label: '밤하늘'),
  ];

  /// 고를 수 있는 배경 전부(다시 그리기 패널 + 그림 테마).
  static final allPlaces = [
    ...places,
    for (final p in themePlaces)
      if (!places.any((o) => o.value == p.value)) p,
  ];

  static const palettes = [
    (value: 'pastel', label: '파스텔'),
    (value: 'warm', label: '따뜻한 색'),
    (value: 'vivid', label: '선명한 색'),
    (value: 'muted', label: '차분한 색'),
  ];

  /// 그림의 표현. 고르지 않으면 현실적인 일상 장면이다.
  static const looks = [(value: 'dreamy', label: '몽환적')];

  static const extraOptions = [
    (value: 'butterfly', label: '나비'),
    (value: 'star', label: '별'),
    (value: 'flower', label: '꽃'),
    (value: 'house', label: '작은 집'),
  ];

  /// 비어 있으면 일기에서 가장 중요한 순간을 그린다.
  final String event;
  final String place;
  final String? mood;
  final String? palette;
  final List<String> extras;
  final String wish;

  /// '몽환적'을 골랐는지. 색과 연출만 바뀌고 장소·인물·사건은 그대로다.
  final bool dreamy;

  /// 패널의 데이터 모델(A2UI)에서 읽는다. 목록에 없는 값은 버린다.
  factory DecorChoices.fromData(Map<String, Object?> data) {
    String? one(Object? value, List<({String value, String label})> allowed) {
      final picked = switch (value) {
        final String s => s,
        final List<Object?> l when l.isNotEmpty => l.first,
        _ => null,
      };
      return allowed.any((o) => o.value == picked) ? picked as String : null;
    }

    String text(Object? value) {
      final s = value is String ? value.split(RegExp(r'\s+')).join(' ') : '';
      final trimmed = s.trim();
      return trimmed.length > maxText ? trimmed.substring(0, maxText) : trimmed;
    }

    final extras = data['extras'];
    return DecorChoices(
      event: text(data['event']),
      place: one(data['place'], allPlaces) ?? defaultPlace,
      mood: one(data['mood'], allMoods),
      palette: one(data['palette'], palettes),
      extras: [
        if (extras is List)
          for (final o in extraOptions)
            if (extras.contains(o.value)) o.value,
      ],
      wish: text(data['wish']),
      dreamy: one(data['look'], looks) == 'dreamy',
    );
  }

  /// 패널을 처음 열 때의 데이터 모델.
  static Map<String, Object?> initialData() => {
    'event': '',
    'place': [defaultPlace],
    'mood': <String>[],
    'palette': <String>[],
    'extras': <String>[],
    'wish': '',
    'look': <String>[],
  };

  /// 고른 값을 패널의 데이터 모델로 되돌린다. 저장해 둔 테마로 패널을 다시 열 때 쓴다.
  Map<String, Object?> toData() => {
    'event': event,
    'place': [place],
    'mood': [?mood],
    'palette': [?palette],
    'extras': [...extras],
    'wish': wish,
    'look': [if (dreamy) 'dreamy'],
  };

  /// 그림 테마 패널에 없는 칸(그릴 순간, 곁들일 요소, 표현)과 테마에서 고를 수 없는 값을 비운다.
  /// 예전에 보관한 테마로 패널을 열어도 보이지 않는 값이 남지 않는다.
  DecorChoices forTheme() => DecorChoices(
    place: themePlaces.any((p) => p.value == place) ? place : defaultPlace,
    mood: themeMoods.any((m) => m.value == mood) ? mood : null,
    palette: palette,
    wish: wish,
  );

  /// 보관해 둔 테마를 읽는다. 목록에 없는 값은 [fromData] 처럼 버린다.
  factory DecorChoices.fromJson(Map<String, dynamic> json) =>
      DecorChoices.fromData({
        ...json,
        'look': json['dreamy'] == true ? 'dreamy' : null,
      });

  Map<String, Object?> toJson() => {
    'event': event,
    'place': place,
    'mood': ?mood,
    'palette': ?palette,
    'extras': extras,
    'wish': wish,
    'dreamy': dreamy,
  };
}
