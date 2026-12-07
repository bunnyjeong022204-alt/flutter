import 'decor_catalog.dart';
import 'decor_choices.dart';

/// 다시 그리기 꾸미기 패널의 A2UI 정의(v0.9 메시지).
///
/// 앱 안에 고정해 둔 정의라 AI가 화면을 만들지 않는다. 나중에 서버가 정의를 보내더라도
/// [DecorCatalog] 에 등록한 컴포넌트만 그려진다.
abstract final class DecorPanel {
  static const surfaceId = 'decor';
  static const title = '그림 꾸미기';
  static const photoLabel = '참고 사진 (한 장)';
  static const photoHint =
      '사진의 색감과 밝기를 새 그림에 입혀요. 사진은 이 기기 안에서만 읽고 서버로 보내지 않아요.';
  static const drawLabel = '이대로 그리기';
  static const applyLabel = '새 그림 적용';
  static const cancelLabel = '취소';

  /// 대화 중에 고르는 그림 테마. 미리보기 없이 고른 값만 남긴다.
  static const themeSurfaceId = 'theme';
  static const themeTitle = '그림 테마';
  static const themeHint = '고른 테마는 페이지를 만들 때 그림에 입혀져요. 오늘의 페이지에서 다시 바꿀 수 있어요.';
  static const themeSaveLabel = '테마 적용';
  static const themeWishHint =
      '적은 조건이 먼저 그려져요. 예: 검은 머리 여자 둘, 손에 떡볶이와 텀블러, 벽에 시계, 의자에 앉아 있다. '
      '그릴 수 없는 것은 오늘의 페이지에 따로 알려 드려요.';

  /// 다시 만들기에서는 미리보기 아래에 바로 알린다.
  static const redrawWishHint =
      '적은 조건이 먼저 그려져요. 예: 검은 머리 여자 둘, 손에 떡볶이와 텀블러, 벽에 시계, 침대에 누워 있다. '
      '그릴 수 없는 것은 미리보기 아래에 알려 드려요.';

  static const _version = 'v0.9';

  static List<Map<String, Object?>> options(
    List<({String value, String label})> list,
  ) => [
    for (final o in list) {'value': o.value, 'label': o.label},
  ];

  static Map<String, Object?> _choiceContext() => {
    for (final key in [
      'event',
      'place',
      'mood',
      'palette',
      'extras',
      'wish',
      'look',
    ])
      key: {'path': '/$key'},
  };

  /// [theme] 이면 대화창의 그림 테마 패널이다. 다시 만들기 패널도 그림 테마와 같은 칸
  /// (자유 요청·배경·분위기·색감)을 쓴다(2026-12-07 사용자 요청). 테마 패널은
  /// 사진·미리보기 없이 [initial] 에서 시작해 고른 값을 '테마 적용'으로 돌려준다.
  static List<Map<String, Object?>> messages({
    bool theme = false,
    DecorChoices? initial,
  }) {
    final id = theme ? themeSurfaceId : surfaceId;
    return [
      {
        'version': _version,
        'createSurface': {'surfaceId': id, 'catalogId': DecorCatalog.id},
      },
      {
        'version': _version,
        'updateDataModel': {
          'surfaceId': id,
          'path': '/',
          'value': (initial ?? const DecorChoices()).forTheme().toData(),
        },
      },
      {
        'version': _version,
        'updateComponents': {
          'surfaceId': id,
          'components': _components(theme: theme),
        },
      },
    ];
  }

  /// 자유 요청을 맨 위에 강조하고 배경·분위기·색감만 고른다(2026-12-07 사용자 요청).
  /// 그릴 순간·곁들일 요소·표현 칸은 없다. 다시 만들기 패널은 여기에 참고 사진과 미리보기를 더한다.
  static List<Map<String, Object?>> _components({required bool theme}) {
    final fields = {for (final f in _fields()) f['id']: f};
    return [
      {
        'id': 'root',
        'component': 'DecorPanel',
        'title': theme ? themeTitle : title,
        'children': [
          'wish',
          'place',
          'mood',
          'palette',
          if (!theme) ...['photo', 'preview'],
          'actions',
        ],
      },
      {
        ...fields['wish']!,
        'emphasis': true,
        'hint': theme ? themeWishHint : redrawWishHint,
      },
      fields['place']!,
      fields['mood']!,
      fields['palette']!,
      if (!theme) ...[
        {
          'id': 'photo',
          'component': 'DecorPhoto',
          'label': photoLabel,
          'hint': photoHint,
        },
        {'id': 'preview', 'component': 'DecorPreview', 'label': '미리보기'},
      ],
      {
        'id': 'actions',
        'component': 'DecorRow',
        'children': theme ? ['cancel', 'save'] : ['cancel', 'draw', 'apply'],
      },
      _button('cancel', cancelLabel),
      if (theme)
        _button(
          'save',
          themeSaveLabel,
          primary: true,
          context: _choiceContext(),
        )
      else ...[
        _button('draw', drawLabel, context: _choiceContext()),
        _button('apply', applyLabel, primary: true),
      ],
    ];
  }

  /// 두 패널이 함께 쓰는 고르기 칸.
  static List<Map<String, Object?>> _fields() => [
    {
      'id': 'place',
      'component': 'DecorChoice',
      'label': '배경',
      'hint': '기본은 일기 속 장소, 없으면 도시의 일상 공간이에요.',
      'options': options(DecorChoices.themePlaces),
      'value': {'path': '/place'},
    },
    {
      'id': 'mood',
      'component': 'DecorChoice',
      'label': '분위기',
      'options': options(DecorChoices.themeMoods),
      'value': {'path': '/mood'},
      'optional': true,
    },
    {
      'id': 'palette',
      'component': 'DecorChoice',
      'label': '색감',
      'options': options(DecorChoices.palettes),
      'value': {'path': '/palette'},
      'optional': true,
    },
    {
      'id': 'wish',
      'component': 'DecorText',
      'label': '자유 요청',
      'placeholder': '예: 조금 더 따뜻한 느낌으로',
      'value': {'path': '/wish'},
      'maxLength': DecorChoices.maxText,
    },
  ];

  static Map<String, Object?> _button(
    String kind,
    String label, {
    bool primary = false,
    Map<String, Object?>? context,
  }) => {
    'id': kind,
    'component': 'DecorButton',
    'label': label,
    'kind': kind,
    'primary': primary,
    'action': {
      'event': {'name': kind, 'context': ?context},
    },
  };
}
