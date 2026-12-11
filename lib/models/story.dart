import '../features/decorate/decor_choices.dart';
import 'chat_message.dart';

/// 제목과 본문의 길이 제한. 서버(backend/providers.py)와 같다.
const maxTitleLength = 40;
const maxBodyLength = 1500;

/// 제목을 만들지 못했거나 사용자가 비워 두었을 때 쓰는 제목. 서버(backend/mock_story.py)와 같다.
const defaultTitle = '오늘의 이야기';

/// 기존 기록 본문 뒤에 새 글을 이을 때 사이에 두는 빈 줄.
const appendSeparator = '\n\n';

/// 'yyyy-mm-dd'. 한 날짜에 한 페이지를 둔다.
/// 자유 요청 가운데 그리지 못한 것의 안내 한 줄. 오늘의 페이지와 다시 만들기 미리보기에 쓴다.
/// 그리지 못한 요청의 안내 한 번('{키워드}는 그릴 수 없는 그림이에요', 2026-12-07 사용자 요청).
String wishUnmetText(List<String> unmet) => [
  for (final note in unmet)
    if (note.trim().isNotEmpty)
      note.trim().endsWith('.') ? note.trim() : '${note.trim()}.',
].join(' ');

String dateKey(DateTime at) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${at.year}-${two(at.month)}-${two(at.day)}';
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// 대표 장면의 설명. 이름은 backend/prompts.py 의 목록과 같다.
class SceneSpec {
  const SceneSpec({
    required this.description,
    required this.background,
    required this.weather,
    required this.objects,
    this.expression = 'calm',
    this.dreamy = false,
    this.tint,
    this.pose = 'stand',
    this.hair,
    this.hairLength,
    this.outfit,
    this.genders = const [],
    this.held = const [],
    this.unmet = const [],
    this.blocked = false,
    this.palette,
  });

  factory SceneSpec.fromJson(Map<String, dynamic> json) => SceneSpec(
    description: json['description'] as String? ?? '',
    background: json['background'] as String,
    weather: json['weather'] as String,
    objects: (json['objects'] as List).whereType<String>().toList(),
    expression: expressions.contains(json['expression'])
        ? json['expression'] as String
        : 'calm',
    dreamy: json['dreamy'] == true,
    tint: json['tint'] is int ? json['tint'] as int : null,
    pose: poses.contains(json['pose']) ? json['pose'] as String : 'stand',
    hair: json['hair'] is String ? json['hair'] as String : null,
    hairLength: const ['long', 'short'].contains(json['hairLength'])
        ? json['hairLength'] as String
        : null,
    outfit: json['outfit'] is String ? json['outfit'] as String : null,
    genders: [
      for (final g in (json['genders'] as List?) ?? const [])
        if (g == 'm' || g == 'f') g as String,
    ],
    held: ((json['held'] as List?) ?? const []).whereType<String>().toList(),
    unmet: ((json['unmet'] as List?) ?? const []).whereType<String>().toList(),
    blocked: json['blocked'] == true,
    palette: DecorChoices.paletteColors.containsKey(json['palette'])
        ? json['palette'] as String
        : null,
  );

  /// 인물의 표정. 사용자가 말한 감정이나 보이는 상황(잠든·춤추는)에 맞춘다. 없으면 calm.
  static const expressions = [
    'calm',
    'smile',
    'sad',
    'surprised',
    'sleepy',
    'angry',
  ];

  /// 주인공의 자세. 서 있기·앉기·누워 있기·춤추기.
  static const poses = ['stand', 'sit', 'squat', 'lie', 'dance'];

  final String description;
  final String background;
  final String weather;
  final List<String> objects;
  final String expression;

  /// 다시 그리기 패널에서 '몽환적'을 고른 그림. 아니면 현실적인 일상 장면으로 그린다.
  /// 표현만 바뀌고 장소·인물·사건은 같다.
  final bool dreamy;

  /// 참고 사진에서 읽은 대표 색(ARGB). 실 색에 살짝 입힌다. 사진 자체는 두지 않는다.
  final int? tint;

  /// 주인공의 자세([poses]).
  final String pose;

  /// 자유 요청에서 읽은 인물 조건(2026-12-07 사용자 요청). 없으면 한국인 느낌의 기본 머리색·옷이다.
  /// 색 이름은 backend/wish_rules.py 의 COLORS 와 같다.
  final String? hair;

  /// 'long' 또는 'short'. 없으면 성별이나 기본값을 따른다.
  final String? hairLength;

  /// 옷 색 이름. 모든 인물에게 입힌다.
  final String? outfit;

  /// 인물마다의 성별('m'·'f'). 앞에서부터 차례로 쓴다.
  final List<String> genders;

  /// 자유 요청에서 손에 들어 달라고 한 물건(도안 이름). 이것부터 손에 든다.
  final List<String> held;

  /// 자유 요청 가운데 그리지 못한 것의 안내. 그림을 만든 때에 한 번 알린다.
  final List<String> unmet;

  /// 자유 요청에서 그릴 수 있는 것이 없었다(그릴 수 없는 것·성적인 요청뿐).
  /// 다시 만들기에서는 다른 그림으로 바꾸지 않고 지금 그림을 그대로 둔 채 안내만 한다.
  final bool blocked;

  /// 그림 테마·다시 만들기에서 고른 색 조합([DecorChoices.palettes]). 옷·벽과 그림 전체에 입힌다.
  final String? palette;

  /// 고른 색 조합의 색(ARGB). 고르지 않았으면 null.
  List<int>? get paletteColors => DecorChoices.paletteColors[palette];

  /// 그림 전체에 은은하게 입히는 색: 참고 사진의 색, 없으면 색 조합의 평균 색.
  int? get wash {
    if (tint != null) return tint;
    final colors = paletteColors;
    if (colors == null) return null;
    int mean(int shift) =>
        colors.map((c) => (c >> shift) & 0xFF).reduce((a, b) => a + b) ~/
        colors.length;
    return 0xFF000000 | mean(16) << 16 | mean(8) << 8 | mean(0);
  }

  SceneSpec copyWith({String? weather, int? tint}) => SceneSpec(
    description: description,
    background: background,
    weather: weather ?? this.weather,
    objects: objects,
    expression: expression,
    dreamy: dreamy,
    tint: tint ?? this.tint,
    pose: pose,
    hair: hair,
    hairLength: hairLength,
    outfit: outfit,
    genders: genders,
    held: held,
    unmet: unmet,
    blocked: blocked,
    palette: palette,
  );

  Map<String, dynamic> toJson() => {
    'description': description,
    'background': background,
    'weather': weather,
    'objects': objects,
    'expression': expression,
    'dreamy': dreamy,
    'tint': ?tint,
    if (pose != 'stand') 'pose': pose,
    'hair': ?hair,
    'hairLength': ?hairLength,
    'outfit': ?outfit,
    if (genders.isNotEmpty) 'genders': genders,
    if (held.isNotEmpty) 'held': held,
    if (unmet.isNotEmpty) 'unmet': unmet,
    if (blocked) 'blocked': true,
    'palette': ?palette,
  };
}

/// 그림의 화풍. 페이지마다 따로 고른다.
enum PictureStyle {
  yarn('털실'),
  cross('자수');

  const PictureStyle(this.label);

  final String label;

  static PictureStyle fromName(Object? name) => values.firstWhere(
    (style) => style.name == name,
    orElse: () => PictureStyle.yarn,
  );
}

/// 한 날짜의 글과 그림. 저장하기 전에도, 저장한 뒤에도 같은 모양이다.
class StoryPage {
  const StoryPage({
    required this.title,
    required this.body,
    required this.scene,
    required this.seed,
    required this.isMock,
    this.style = PictureStyle.yarn,
    this.noPicture = false,
    this.imageId,
  });

  factory StoryPage.fromJson(Map<String, dynamic> json) => StoryPage(
    title: json['title'] as String,
    body: json['body'] as String,
    scene: SceneSpec.fromJson(json['scene'] as Map<String, dynamic>),
    seed: json['seed'] as int,
    isMock: json['isMock'] as bool? ?? false,
    style: PictureStyle.fromName(json['style']),
    noPicture: json['noPicture'] == true,
    imageId: json['imageId'] is String && (json['imageId'] as String).isNotEmpty
        ? json['imageId'] as String
        : null,
  );

  final String title;
  final String body;
  final SceneSpec scene;

  /// 그림 배치를 정한 번호. 장면과 이 번호가 같으면 늘 같은 그림이 된다.
  /// 다시 만들기를 고를 때만 올린다.
  final int seed;

  /// 실제 AI가 아니라 임시 응답으로 만든 페이지.
  final bool isMock;

  /// 이 페이지의 그림 화풍.
  final PictureStyle style;

  /// 그림 없이 둔 페이지(2026-12-10). 설정에서 오늘의 페이지 그림 만들기를 껐거나 다이어리에서
  /// 그림을 버렸을 때다. 장면 정보는 그대로 두되 그림으로 그리지 않는다.
  final bool noPicture;

  /// AI 그림(2026-12-11 사용자 결정: Cloudflare 무료 플랜으로 만든 그림이 기본). 이 브라우저의
  /// 그림 저장소(IndexedDB)에 있는 그림의 이름이다. 없으면 장면으로 털실·자수 그림을 그린다.
  /// 한 기록에는 그림 한 장만 둔다: AI 그림이 있으면 털실 그림 대신 그것을 보여 준다.
  final String? imageId;

  /// 그려 보여 줄 장면. 그림 없이 둔 페이지면 null.
  SceneSpec? get shownScene => noPicture ? null : scene;

  /// 보여 줄 AI 그림의 이름. 그림 없이 둔 페이지면 null.
  String? get shownImageId => noPicture ? null : imageId;

  StoryPage copyWith({
    String? title,
    String? body,
    SceneSpec? scene,
    int? seed,
    bool? isMock,
    PictureStyle? style,
    bool? noPicture,
    String? imageId,
    bool clearImage = false,
  }) => StoryPage(
    title: title ?? this.title,
    body: body ?? this.body,
    scene: scene ?? this.scene,
    seed: seed ?? this.seed,
    isMock: isMock ?? this.isMock,
    style: style ?? this.style,
    noPicture: noPicture ?? this.noPicture,
    imageId: clearImage ? null : imageId ?? this.imageId,
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'scene': scene.toJson(),
    'seed': seed,
    'isMock': isMock,
    'style': style.name,
    if (noPicture) 'noPicture': true,
    'imageId': ?imageId,
  };
}

/// 저장한 하루. 다이어리의 날짜 한 쪽이 이 기록의 글과 그림을 함께 보여 준다.
class DailyRecord {
  const DailyRecord({
    required this.id,
    required this.date,
    required this.page,
    required this.conversation,
    required this.updatedAt,
    this.createdAt,
    this.additions = const [],
    this.journal = const JournalLayout(),
    this.pictureDecor = const JournalLayout(),
    this.pageDecor,
    this.originalEdit,
    this.diaryId,
  });

  factory DailyRecord.fromJson(Map<String, dynamic> json) {
    final updatedAt = DateTime.parse(json['updatedAt'] as String);
    return DailyRecord(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      page: StoryPage.fromJson(json['page'] as Map<String, dynamic>),
      conversation: _messages(json['conversation']),
      updatedAt: updatedAt,
      createdAt: json['createdAt'] == null
          ? updatedAt
          : DateTime.parse(json['createdAt'] as String),
      additions: [
        if (json['additions'] is List)
          for (final a in json['additions'] as List)
            if (a is String) a,
      ],
      journal: json['journal'] is Map<String, dynamic>
          ? JournalLayout.fromJson(json['journal'] as Map<String, dynamic>)
          : const JournalLayout(),
      pictureDecor: json['pictureDecor'] is Map<String, dynamic>
          ? JournalLayout.fromJson(json['pictureDecor'] as Map<String, dynamic>)
          : const JournalLayout(),
      pageDecor: json['pageDecor'] is Map<String, dynamic>
          ? JournalLayout.fromJson(json['pageDecor'] as Map<String, dynamic>)
          : null,
      originalEdit: json['originalEdit'] is String
          ? json['originalEdit'] as String
          : null,
      diaryId:
          json['diaryId'] is String && (json['diaryId'] as String).isNotEmpty
          ? json['diaryId'] as String
          : null,
    );
  }

  final String id;
  final DateTime date;
  final StoryPage page;
  final List<ChatMessage> conversation;
  final DateTime updatedAt;

  /// 실제로 처음 기록을 만든 시각. 예전 데이터는 [updatedAt]을 대신 쓴다.
  final DateTime? createdAt;

  /// 일지의 글 수정에서 사용자가 직접 덧붙인 글. AI 정리글 뒤에도 이어 붙지만,
  /// 사용자의 원문으로 따로 남겨 둔다.
  final List<String> additions;

  /// 일지 한 쪽의 사진 자리와 손글씨·형광펜.
  final JournalLayout journal;

  /// 그림 위에 얹은 손글씨·형광펜. 그림(장면)과 따로 저장해 원본 그림은 그대로 둔다.
  /// 좌표는 그림 칸 너비를 1로 잰 값이다. 예전 기록에서 읽기만 하고, 새 꾸밈은 [pageDecor] 에 둔다.
  final JournalLayout pictureDecor;

  /// 날짜 한 쪽 전체에 얹은 꾸밈(사진 스티커, 손글씨, 형광펜). 좌표는 쪽 너비를 1로 잰 값이고
  /// 쪽 맨 위(날짜 줄)가 0이다(2026-12-04 사용자 요청: 쪽 전체를 한꺼번에 꾸민다).
  /// 꾸미기에서 한 번 저장하면 예전의 [journal]·[pictureDecor] 꾸밈이 같은 자리 그대로 여기로
  /// 옮겨 오고 두 칸은 비워진다. 그 전에는 null 이고, 화면은 예전 꾸밈을 쪽 좌표로 바꿔 그린다.
  final JournalLayout? pageDecor;

  /// 글 수정에서 사용자가 고친 원문. 있으면 대화 속 원래 말 대신 이 글을 원문으로 보여 준다.
  /// 대화 기록 자체는 지우지 않는다. 그 뒤에 이어 쓴 글은 [additions] 에 붙는다.
  final String? originalEdit;

  /// 이 기록이 든 다이어리의 내부 ID(2026-12-10, 여러 다이어리 지원 1단계).
  /// 예전에 저장한 기록에는 없고(null), [Library] 가 기존 기록을 담은 기본 다이어리로 읽는다.
  /// 같은 다이어리 안에서만 날짜당 기록 하나다.
  final String? diaryId;

  /// 다이어리만 바꾼 같은 기록. 다른 내용은 그대로다.
  DailyRecord inDiary(String diaryId) => DailyRecord(
    id: id,
    date: date,
    page: page,
    conversation: conversation,
    updatedAt: updatedAt,
    createdAt: createdAt,
    additions: additions,
    journal: journal,
    pictureDecor: pictureDecor,
    pageDecor: pageDecor,
    originalEdit: originalEdit,
    diaryId: diaryId,
  );

  DateTime get firstSavedAt => createdAt ?? updatedAt;

  /// 사용자의 원문: 대화에서 직접 쓴(또는 말해서 인식된) 말과 덧붙인 글. AI 답과 정리글은 없다.
  String get originalText => [
    if (originalEdit != null)
      originalEdit!.trim()
    else
      for (final m in conversation)
        if (m.role == ChatRole.user && m.text.trim().isNotEmpty) m.text.trim(),
    for (final a in additions)
      if (a.trim().isNotEmpty) a.trim(),
  ].join('\n');

  /// 같은 날짜에 새로 나눈 이야기를 이 기록 뒤에 잇는다. ID, 날짜, 최초 작성 시각, 제목, 그림,
  /// 사진 자리는 그대로다. [body] 는 본문 뒤에, [original] 은 사용자의 원문으로 덧붙인다.
  DailyRecord appended({
    required String body,
    required String original,
    required DateTime at,
  }) => copyWith(
    page: page.copyWith(
      body: body.isEmpty ? page.body : '${page.body}$appendSeparator$body',
    ),
    additions: original.isEmpty ? additions : [...additions, original],
    updatedAt: at,
  );

  DailyRecord withPage(StoryPage page, DateTime at) =>
      copyWith(page: page, updatedAt: at);

  DailyRecord copyWith({
    StoryPage? page,
    DateTime? updatedAt,
    List<String>? additions,
    JournalLayout? journal,
    JournalLayout? pictureDecor,
    JournalLayout? pageDecor,
    String? originalEdit,
  }) => DailyRecord(
    id: id,
    date: date,
    page: page ?? this.page,
    conversation: conversation,
    updatedAt: updatedAt ?? this.updatedAt,
    createdAt: createdAt ?? this.updatedAt,
    additions: additions ?? this.additions,
    journal: journal ?? this.journal,
    pictureDecor: pictureDecor ?? this.pictureDecor,
    pageDecor: pageDecor ?? this.pageDecor,
    originalEdit: originalEdit ?? this.originalEdit,
    diaryId: diaryId,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': dateKey(date),
    'page': page.toJson(),
    'conversation': [for (final m in conversation) m.toJson()],
    'updatedAt': updatedAt.toIso8601String(),
    'createdAt': firstSavedAt.toIso8601String(),
    if (additions.isNotEmpty) 'additions': additions,
    if (!journal.isEmpty) 'journal': journal.toJson(),
    if (!pictureDecor.isEmpty) 'pictureDecor': pictureDecor.toJson(),
    if (pageDecor case final decor?) 'pageDecor': decor.toJson(),
    'originalEdit': ?originalEdit,
    'diaryId': ?diaryId,
  };
}

/// 일지 한 쪽의 꾸밈. 좌표는 모두 종이 너비를 1로 잰 값이라 화면 크기가 달라도 같은 자리에 온다.
/// 사진 자체는 이 기기의 저장소(IndexedDB)에 따로 두고([Library.photosFor]) 여기에는 자리와 이름만 둔다.
/// 사진 스티커는 개수 제한이 없다(2026-12-11 사용자 결정). 예전의 사진 한 장(`photo`)도 읽는다.
class JournalLayout {
  const JournalLayout({this.photos = const [], this.strokes = const []});

  factory JournalLayout.fromJson(Map<String, dynamic> json) => JournalLayout(
    photos: [
      if (json['photos'] is List)
        for (final p in json['photos'] as List)
          if (p is Map<String, dynamic>) PhotoPlacement.fromJson(p),
      // 예전 기록: 날짜마다 한 장, 이름 없이 자리만 있었다.
      if (json['photos'] is! List && json['photo'] is Map<String, dynamic>)
        PhotoPlacement.fromJson(json['photo'] as Map<String, dynamic>),
    ],
    strokes: [
      if (json['strokes'] is List)
        for (final s in json['strokes'] as List)
          if (s is Map<String, dynamic>) InkStroke.fromJson(s),
    ],
  );

  /// 붙인 순서대로. 뒤의 사진이 위에 놓인다.
  final List<PhotoPlacement> photos;
  final List<InkStroke> strokes;

  bool get isEmpty => photos.isEmpty && strokes.isEmpty;

  JournalLayout withPhotos(List<PhotoPlacement> photos) =>
      JournalLayout(photos: photos, strokes: strokes);

  JournalLayout withStrokes(List<InkStroke> strokes) =>
      JournalLayout(photos: photos, strokes: strokes);

  /// 이름 없는(예전) 사진에 [id] 를 붙인다.
  JournalLayout namingPhotos(String id) => photos.every((p) => p.id != null)
      ? this
      : withPhotos([for (final p in photos) p.id == null ? p.withId(id) : p]);

  Map<String, dynamic> toJson() => {
    if (photos.isNotEmpty) 'photos': [for (final p in photos) p.toJson()],
    if (strokes.isNotEmpty) 'strokes': [for (final s in strokes) s.toJson()],
  };
}

/// 종이 위 사진의 자리. [x], [y], [width] 는 종이 너비 기준, [aspect] 는 사진의 가로/세로.
/// [id] 는 이 기기 저장소의 사진 이름이다. 예전 기록의 사진은 이름이 없다(null).
class PhotoPlacement {
  const PhotoPlacement({
    required this.x,
    required this.y,
    required this.width,
    required this.aspect,
    this.rotation = 0,
    this.id,
  });

  factory PhotoPlacement.fromJson(Map<String, dynamic> json) => PhotoPlacement(
    id: json['id'] is String ? json['id'] as String : null,
    x: (json['x'] as num).toDouble(),
    y: (json['y'] as num).toDouble(),
    width: (json['w'] as num).toDouble(),
    aspect: (json['ar'] as num).toDouble(),
    rotation: (json['rot'] as num?)?.toDouble() ?? 0,
  );

  final double x;
  final double y;
  final double width;
  final double aspect;

  /// 라디안.
  final double rotation;

  final String? id;

  double get height => width / aspect;

  PhotoPlacement withId(String id) => PhotoPlacement(
    x: x,
    y: y,
    width: width,
    aspect: aspect,
    rotation: rotation,
    id: id,
  );

  PhotoPlacement copyWith({
    double? x,
    double? y,
    double? width,
    double? rotation,
  }) => PhotoPlacement(
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    aspect: aspect,
    rotation: rotation ?? this.rotation,
    id: id,
  );

  Map<String, dynamic> toJson() => {
    'id': ?id,
    'x': x,
    'y': y,
    'w': width,
    'ar': aspect,
    if (rotation != 0) 'rot': rotation,
  };
}

/// 손글씨 펜 또는 형광펜 한 획. 점은 종이 너비 기준 좌표.
class InkStroke {
  const InkStroke({
    required this.highlighter,
    required this.color,
    required this.size,
    required this.points,
  });

  factory InkStroke.fromJson(Map<String, dynamic> json) => InkStroke(
    highlighter: json['hl'] == true,
    color: json['c'] as int,
    size: (json['s'] as num).toDouble(),
    points: [
      for (final p in json['p'] as List)
        (x: ((p as List)[0] as num).toDouble(), y: (p[1] as num).toDouble()),
    ],
  );

  final bool highlighter;

  /// ARGB.
  final int color;

  /// 종이 너비 기준 굵기.
  final double size;
  final List<({double x, double y})> points;

  Map<String, dynamic> toJson() => {
    if (highlighter) 'hl': true,
    'c': color,
    's': size,
    'p': [
      for (final p in points)
        [
          double.parse(p.x.toStringAsFixed(4)),
          double.parse(p.y.toStringAsFixed(4)),
        ],
    ],
  };
}

/// 아직 저장하지 않은 통화. 화면을 닫아도 내용이 남도록 보관한다.
class CallDraft {
  const CallDraft({
    required this.sessionId,
    required this.startedAt,
    required this.messages,
    this.page,
    this.supportNotice,
    this.diaryDate,
    this.theme,
    this.appendConfirmedOn,
    this.typing = '',
    this.diaryId,
  });

  factory CallDraft.fromJson(Map<String, dynamic> json) {
    final startedAt = DateTime.parse(json['startedAt'] as String);
    return CallDraft(
      sessionId: json['sessionId'] as String,
      startedAt: startedAt,
      messages: _messages(json['messages']),
      page: json['page'] == null
          ? null
          : StoryPage.fromJson(json['page'] as Map<String, dynamic>),
      supportNotice: json['supportNotice'] as String?,
      diaryDate: json['diaryDate'] == null
          ? _dateOnly(startedAt)
          : DateTime.parse(json['diaryDate'] as String),
      theme: json['theme'] is Map<String, dynamic>
          ? DecorChoices.fromJson(json['theme'] as Map<String, dynamic>)
          : null,
      appendConfirmedOn: json['appendConfirmedOn'] is String
          ? DateTime.parse(json['appendConfirmedOn'] as String)
          : null,
      typing: json['typing'] as String? ?? '',
      diaryId:
          json['diaryId'] is String && (json['diaryId'] as String).isNotEmpty
          ? json['diaryId'] as String
          : null,
    );
  }

  final String sessionId;
  final DateTime startedAt;
  final List<ChatMessage> messages;

  /// 만들어 둔 페이지. 있으면 다시 만들지 않는다.
  final StoryPage? page;

  /// 위기 신호가 있었던 통화에 서버가 붙이는 도움 안내.
  final String? supportNotice;

  /// 사용자가 기록하려는 날짜. 예전 통화 기록은 시작 날짜로 읽는다.
  final DateTime? diaryDate;

  /// 대화 중에 고른 그림 테마. 페이지를 만들 때 그림에 입힌다. 고르지 않았으면 null.
  final DecorChoices? theme;

  /// 대화창에서 날짜를 고를 때 '추가하기'로 이어 쓰기를 이미 확인한 날짜.
  /// 저장하는 날짜가 이 날이면 다시 묻지 않는다.
  final DateTime? appendConfirmedOn;

  /// 대화창 입력줄에 적다 만 글(보내지 않은 글). 오늘의 페이지에서 대화로 돌아오면 되살린다.
  final String typing;

  /// 이 대화를 저장할 다이어리의 내부 ID(2026-12-10 사용자 결정). 예전 초안에는 없고(null),
  /// 그때는 기존 기록을 담은 기본 다이어리에 저장한다.
  final String? diaryId;

  /// 저장할 다이어리만 바꾼다. 다른 다이어리의 같은 날짜에 이어 쓰기 확인은 다시 받아야 하므로 지운다.
  CallDraft withDiary(String id) => CallDraft(
    sessionId: sessionId,
    startedAt: startedAt,
    messages: messages,
    page: page,
    supportNotice: supportNotice,
    diaryDate: diaryDate,
    theme: theme,
    appendConfirmedOn: id == diaryId ? appendConfirmedOn : null,
    typing: typing,
    diaryId: id,
  );

  /// 이 날짜의 기존 기록에 이어 쓰기를 이미 확인했는지.
  bool appendConfirmedFor(DateTime date) =>
      appendConfirmedOn != null &&
      _dateOnly(appendConfirmedOn!) == _dateOnly(date);

  DateTime get targetDate => _dateOnly(diaryDate ?? startedAt);

  /// 사용자가 한마디라도 남겼는지. 없으면 페이지를 만들지 않는다.
  bool get hasStory => messages.any((m) => m.role == ChatRole.user);

  CallDraft withPage(StoryPage page, {String? supportNotice}) => CallDraft(
    sessionId: sessionId,
    startedAt: startedAt,
    messages: messages,
    page: page,
    supportNotice: supportNotice ?? this.supportNotice,
    diaryDate: diaryDate,
    theme: theme,
    appendConfirmedOn: appendConfirmedOn,
    typing: typing,
    diaryId: diaryId,
  );

  CallDraft withDiaryDate(DateTime date) => CallDraft(
    sessionId: sessionId,
    startedAt: startedAt,
    messages: messages,
    page: page,
    supportNotice: supportNotice,
    diaryDate: _dateOnly(date),
    theme: theme,
    appendConfirmedOn: appendConfirmedOn,
    typing: typing,
    diaryId: diaryId,
  );

  Map<String, dynamic> toJson() => {
    'sessionId': sessionId,
    'startedAt': startedAt.toIso8601String(),
    'messages': [for (final m in messages) m.toJson()],
    'page': page?.toJson(),
    'supportNotice': supportNotice,
    'diaryDate': dateKey(targetDate),
    'theme': ?theme?.toJson(),
    if (appendConfirmedOn case final on?) 'appendConfirmedOn': dateKey(on),
    if (typing.isNotEmpty) 'typing': typing,
    'diaryId': ?diaryId,
  };
}

List<ChatMessage> _messages(Object? json) => [
  for (final m in json as List) ChatMessage.fromJson(m as Map<String, dynamic>),
];
