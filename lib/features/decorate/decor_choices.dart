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

  /// 색감: 글자 대신 색 조합 미리보기로 고른다(2026-12-07 사용자 요청, Figma il-flio 43:27 의
  /// Frame 6~11). 이름은 화면 읽기용이다. 서버(backend/decor.py PALETTES)와 같은 값을 쓴다.
  static const palettes = [
    (value: 'dusk', label: '보라·주황·노랑·연두·파랑'),
    (value: 'periwinkle', label: '연보라·남색·하늘·세이지'),
    (value: 'rose', label: '진청록·로즈·분홍·살구·마젠타'),
    (value: 'sage', label: '세이지·초록·짙은 보라'),
    (value: 'peach', label: '노랑·크림·분홍·청록·코랄'),
    (value: 'espresso', label: '검정·버건디·흰색·갈색'),
  ];

  /// 색 조합의 색. 칩에 보이는 순서(왼쪽부터)이고, 그림에도 이 색들이 입혀진다.
  static const paletteColors = <String, List<int>>{
    'dusk': [0xFF58355E, 0xFFE03616, 0xFFFFF689, 0xFFCFFFB0, 0xFF5998C5],
    'periwinkle': [0xFFEEEEFF, 0xFF7F7CAF, 0xFF9FB4C7, 0xFF28587B, 0xFF9FB798],
    'rose': [0xFF002A32, 0xFFC4A29E, 0xFFEBA6A9, 0xFFFFC6AC, 0xFFF40076],
    'sage': [0xFFA4B494, 0xFFBEC5AD, 0xFF3B5249, 0xFF519872, 0xFF34252F],
    'peach': [0xFFF6BD60, 0xFFF7EDE2, 0xFFF5CAC3, 0xFF84A59D, 0xFFF28482],
    'espresso': [0xFF0A0908, 0xFF49111C, 0xFFF2F4F3, 0xFFA9927D, 0xFF5E503F],
  };

  /// 패널에 넘길 색 조합 선택지(색은 #RRGGBB).
  static List<Map<String, Object?>> paletteOptions() => [
    for (final p in palettes)
      {
        'value': p.value,
        'label': p.label,
        'colors': [
          for (final c in paletteColors[p.value]!)
            '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
        ],
      },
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
