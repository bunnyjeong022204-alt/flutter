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
  static const photoHint = '사진의 색감과 밝기를 새 그림에 입혀요. 사진은 이 기기 안에서만 읽고 서버로 보내지 않아요.';
  static const drawLabel = '이대로 그리기';
  static const lookHint = '고르지 않으면 실제로 있을 법한 일상 장면으로 그려요. 몽환적은 색과 연출만 바뀌고 장소·사람·사건은 그대로예요.';
  static const applyLabel = '새 그림 적용';
  static const cancelLabel = '취소';

  static const _version = 'v0.9';

  static List<Map<String, Object?>> options(
    List<({String value, String label})> list,
  ) => [
    for (final o in list) {'value': o.value, 'label': o.label},
  ];

  static Map<String, Object?> _choiceContext() => {
    for (final key in ['event', 'place', 'mood', 'palette', 'extras', 'wish', 'look'])
      key: {'path': '/$key'},
  };

  static List<Map<String, Object?>> messages() => [
    {
      'version': _version,
      'createSurface': {'surfaceId': surfaceId, 'catalogId': DecorCatalog.id},
    },
    {
      'version': _version,
      'updateDataModel': {
        'surfaceId': surfaceId,
        'path': '/',
        'value': DecorChoices.initialData(),
      },
    },
    {
      'version': _version,
      'updateComponents': {
        'surfaceId': surfaceId,
        'components': [
          {
            'id': 'root',
            'component': 'DecorPanel',
            'title': title,
            'children': [
              'event',
              'place',
              'mood',
              'palette',
              'extras',
              'wish',
              'look',
              'photo',
              'preview',
              'actions',
            ],
          },
          {
            'id': 'event',
            'component': 'DecorText',
            'label': '그릴 순간',
            'hint': '비워 두면 일기에서 가장 중요한 순간을 그려요.',
            'placeholder': '예: 친구와 우산을 같이 쓴 순간',
            'value': {'path': '/event'},
            'maxLength': DecorChoices.maxText,
          },
          {
            'id': 'place',
            'component': 'DecorChoice',
            'label': '배경',
            'hint': '기본은 일기 속 장소, 없으면 도시의 일상 공간이에요.',
            'options': options(DecorChoices.places),
            'value': {'path': '/place'},
          },
          {
            'id': 'mood',
            'component': 'DecorChoice',
            'label': '분위기',
            'options': options(DecorChoices.moods),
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
            'id': 'extras',
            'component': 'DecorChoice',
            'label': '곁들일 요소',
            'hint': '사건을 가리지 않게 남는 자리에만 놓여요. 나비는 작은 새로, 별은 밤하늘로 수놓아요.',
            'options': options(DecorChoices.extraOptions),
            'value': {'path': '/extras'},
            'multiple': true,
          },
          {
            'id': 'wish',
            'component': 'DecorText',
            'label': '자유 요청',
            'placeholder': '예: 조금 더 따뜻한 느낌으로',
            'value': {'path': '/wish'},
            'maxLength': DecorChoices.maxText,
          },
          {
            'id': 'look',
            'component': 'DecorChoice',
            'label': '표현',
            'hint': lookHint,
            'options': options(DecorChoices.looks),
            'value': {'path': '/look'},
            'optional': true,
          },
          {
            'id': 'photo',
            'component': 'DecorPhoto',
            'label': photoLabel,
            'hint': photoHint,
          },
          {'id': 'preview', 'component': 'DecorPreview', 'label': '미리보기'},
          {
            'id': 'actions',
            'component': 'DecorRow',
            'children': ['cancel', 'draw', 'apply'],
          },
          _button('cancel', cancelLabel),
          _button('draw', drawLabel, context: _choiceContext()),
          _button('apply', applyLabel, primary: true),
        ],
      },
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
