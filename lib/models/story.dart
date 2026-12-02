import 'chat_message.dart';

/// 제목과 본문의 길이 제한. 서버(backend/providers.py)와 같다.
const maxTitleLength = 40;
const maxBodyLength = 1500;

/// 'yyyy-mm-dd'. 한 날짜에 한 페이지를 둔다.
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
  );

  /// 인물의 표정. 사용자가 말한 감정이 없으면 calm.
  static const expressions = ['calm', 'smile', 'sad', 'surprised'];

  final String description;
  final String background;
  final String weather;
  final List<String> objects;
  final String expression;

  /// 다시 그리기 패널에서 '몽환적'을 고른 그림. 아니면 현실적인 일상 장면으로 그린다.
  /// 표현만 바뀌고 장소·인물·사건은 같다.
  final bool dreamy;

  Map<String, dynamic> toJson() => {
    'description': description,
    'background': background,
    'weather': weather,
    'objects': objects,
    'expression': expression,
    'dreamy': dreamy,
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
  });

  factory StoryPage.fromJson(Map<String, dynamic> json) => StoryPage(
    title: json['title'] as String,
    body: json['body'] as String,
    scene: SceneSpec.fromJson(json['scene'] as Map<String, dynamic>),
    seed: json['seed'] as int,
    isMock: json['isMock'] as bool? ?? false,
    style: PictureStyle.fromName(json['style']),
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

  StoryPage copyWith({
    String? title,
    String? body,
    SceneSpec? scene,
    int? seed,
    bool? isMock,
    PictureStyle? style,
  }) => StoryPage(
    title: title ?? this.title,
    body: body ?? this.body,
    scene: scene ?? this.scene,
    seed: seed ?? this.seed,
    isMock: isMock ?? this.isMock,
    style: style ?? this.style,
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'scene': scene.toJson(),
    'seed': seed,
    'isMock': isMock,
    'style': style.name,
  };
}

/// 저장한 하루. 일기책과 나의 그림책이 이 기록 하나를 함께 본다.
class DailyRecord {
  const DailyRecord({
    required this.id,
    required this.date,
    required this.page,
    required this.conversation,
    required this.updatedAt,
    this.createdAt,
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
    );
  }

  final String id;
  final DateTime date;
  final StoryPage page;
  final List<ChatMessage> conversation;
  final DateTime updatedAt;
  /// 실제로 처음 기록을 만든 시각. 예전 데이터는 [updatedAt]을 대신 쓴다.
  final DateTime? createdAt;

  DateTime get firstSavedAt => createdAt ?? updatedAt;

  DailyRecord withPage(StoryPage page, DateTime at) => DailyRecord(
    id: id,
    date: date,
    page: page,
    conversation: conversation,
    updatedAt: at,
    createdAt: createdAt ?? updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': dateKey(date),
    'page': page.toJson(),
    'conversation': [for (final m in conversation) m.toJson()],
    'updatedAt': updatedAt.toIso8601String(),
    'createdAt': firstSavedAt.toIso8601String(),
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
  );

  CallDraft withDiaryDate(DateTime date) => CallDraft(
    sessionId: sessionId,
    startedAt: startedAt,
    messages: messages,
    page: page,
    supportNotice: supportNotice,
    diaryDate: _dateOnly(date),
  );

  Map<String, dynamic> toJson() => {
    'sessionId': sessionId,
    'startedAt': startedAt.toIso8601String(),
    'messages': [for (final m in messages) m.toJson()],
    'page': page?.toJson(),
    'supportNotice': supportNotice,
    'diaryDate': dateKey(targetDate),
  };
}

List<ChatMessage> _messages(Object? json) => [
  for (final m in json as List) ChatMessage.fromJson(m as Map<String, dynamic>),
];
