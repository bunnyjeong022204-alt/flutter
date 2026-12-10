import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../models/chat_message.dart';
import '../decorate/decor_choices.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/analytics.dart';
import '../../services/memory_recall.dart';

/// 통화마다 다른 번호. 지난 통화의 응답을 가려낸다.
String newSessionId(DateTime at) =>
    '${at.millisecondsSinceEpoch.toRadixString(36)}-'
    '${Random().nextInt(0x7fffffff).toRadixString(36)}';

/// 통화 한 건의 상태.
class CallController extends ChangeNotifier {
  CallController(
    this._ai, {
    DateTime Function()? clock,
    String? sessionId,
    this.recall,
    CallDraft? resume,
    String? diaryId,
  }) : _clock = clock ?? DateTime.now {
    _diaryId = resume?.diaryId ?? diaryId;
    // 오늘의 페이지에서 돌아왔으면 그 대화를 그대로 이어 간다(2026-12-10 사용자 요청).
    if (resume != null) {
      _startedAt = resume.startedAt;
      this.sessionId = resume.sessionId;
      _messages.addAll(resume.messages);
      _diaryDate = resume.diaryDate;
      _appendConfirmedOn = resume.appendConfirmedOn;
      _theme = resume.theme;
      _page = resume.page;
      _supportNotice = resume.supportNotice;
      _pageFrom = resume.messages.length;
      return;
    }
    _startedAt = _clock();
    this.sessionId = sessionId ?? newSessionId(_startedAt);
    _messages.addAll([
      for (final line in openingLines) ChatMessage(ChatRole.assistant, line),
    ]);
  }

  /// 오늘의 페이지에서 만들고 고친 페이지. 돌아와서 더 이야기하지 않았을 때만 그대로 넘긴다.
  StoryPage? _page;
  String? _supportNotice;

  /// [_page] 를 만든 대화의 말 수. 이보다 말이 늘면 이어서 한 이야기까지 담아 페이지를
  /// 새로 만든다(2026-12-10 사용자 요청).
  int _pageFrom = 0;

  /// 돌아와서 이야기를 더 했는지.
  bool get _talkedMore => _conversation.length != _pageFrom;

  /// 통화를 받으면 상대가 먼저 건네는 말.
  static const openingLines = ['여보세요? 오늘 하루는 어떠셨어요?', '오늘 있었던 일을 적어봐요.'];

  /// 새 대화의 첫 메시지를 보낼 때 한 번만 보여 주는 안내(2026-12-07 사용자 요청).
  /// 화면에만 보이고 AI 요청·보관·저장에는 들어가지 않는다.
  static const wakeNotice =
      '처음 연결할 때 AI 서버를 깨우는 데 최대 1분 정도 걸릴 수 있어요. 잠시 기다려 주세요.';

  final AiService _ai;
  final DateTime Function() _clock;

  /// 이 기기에 저장된 기록에서 지금 대화와 관련 있는 것을 고른다. 없으면 기록을 건네지 않는다.
  /// 관련 있는 지난 기록을 찾는다. [diaryId] 는 이 대화를 저장할 다이어리(없으면 기본 다이어리).
  final List<MemorySnippet> Function(
    List<ChatMessage> conversation,
    String? diaryId,
  )?
  recall;

  late final String sessionId;
  final List<ChatMessage> _messages = [];
  late final DateTime _startedAt;
  bool _waiting = false;

  /// 만들어지는 중인 답. 화면에는 보이지만 보관·저장하지 않는다.
  ChatMessage? _streaming;

  /// 첫 메시지와 함께 띄운 [wakeNotice]. 화면에만 보인다.
  ChatMessage? _notice;
  bool _isMock = false;
  String? _error;

  /// 통화 화면을 벗어난 뒤에 도착한 응답은 버린다.
  bool _disposed = false;

  /// 화면에 보이는 말(안내 포함).
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  /// AI에 보내고 보관하는 대화. 화면 안내와 만들어지는 중인 답은 뺀다.
  List<ChatMessage> get _conversation => [
    for (final m in _messages)
      if (!identical(m, _streaming) && !identical(m, _notice)) m,
  ];
  DateTime get startedAt => _startedAt;
  bool get waiting => _waiting;
  bool get isMock => _isMock;
  String? get error => _error;
  Duration get elapsed => _clock().difference(_startedAt);

  DateTime? _diaryDate;
  DateTime? _appendConfirmedOn;
  DecorChoices? _theme;
  String? _diaryId;

  /// 이 대화를 저장할 다이어리(2026-12-10 사용자 결정). 예전 초안이라 없으면 null(기본 다이어리).
  String? get diaryId => _diaryId;

  /// 저장할 다이어리를 바꾼다. 아직 저장하지 않은 이 대화의 저장 대상만 바뀌고, 이미 저장된 기록은
  /// 옮기거나 고치지 않는다. 다른 다이어리의 같은 날짜에 이어 쓸지는 다시 묻도록 확인을 지운다.
  void chooseDiary(String id) {
    if (id == _diaryId) return;
    _diaryId = id;
    _appendConfirmedOn = null;
    notifyListeners();
  }

  /// 머리줄에서 고른 기록 날짜. 고르지 않았으면 대화를 시작한 날이다.
  DateTime get diaryDate {
    final at = _diaryDate ?? _startedAt;
    return DateTime(at.year, at.month, at.day);
  }

  /// 예전에 대화창에서 고른 그림 테마. 대화창에서는 더 고르지 않지만(2026-12-10) 보관한 값은 이어 간다.
  DecorChoices? get theme => _theme;

  /// 기록 날짜를 바꾼다. [appendConfirmed] 면 그 날짜의 기존 기록에 이어 쓰기로
  /// 이미 확인한 것이라, 오늘의 페이지에서 저장할 때 다시 묻지 않는다.
  void chooseDate(DateTime date, {bool appendConfirmed = false}) {
    _diaryDate = DateTime(date.year, date.month, date.day);
    _appendConfirmedOn = appendConfirmed ? _diaryDate : null;
    notifyListeners();
  }

  /// 지금까지의 통화 내용. [typing] 은 입력줄에 적다 만 글이다.
  CallDraft snapshot({String typing = ''}) => CallDraft(
    sessionId: sessionId,
    startedAt: _startedAt,
    messages: _conversation,
    page: _talkedMore ? null : _page,
    supportNotice: _talkedMore ? null : _supportNotice,
    diaryDate: _diaryDate == null ? null : diaryDate,
    theme: _theme,
    appendConfirmedOn: _appendConfirmedOn,
    typing: typing,
    diaryId: _diaryId,
  );

  Future<void> checkServer() async {
    try {
      final mock = await _ai.checkMockMode();
      if (_disposed) return;
      _isMock = mock;
    } on AiException catch (e) {
      if (_disposed) return;
      _error = e.message;
    }
    notifyListeners();
  }

  /// 메시지를 바로 화면에 올리고 답을 기다린다.
  /// 보내지 못했으면 올린 메시지를 거두고 false 를 돌려준다.
  Future<bool> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _waiting) return false;

    final first = !_messages.any((m) => m.role == ChatRole.user);
    final mine = ChatMessage(ChatRole.user, text);
    _messages.add(mine);
    // 새 대화의 첫 메시지에만, 요청과 함께 바로 안내를 띄운다.
    if (first) {
      _notice = const ChatMessage(ChatRole.assistant, wakeNotice);
      _messages.add(_notice!);
    }
    _waiting = true;
    _error = null;
    notifyListeners();

    try {
      final conversation = _conversation;
      final reply = await _ai.sendMessage(
        sessionId,
        conversation,
        memories: recall?.call(conversation, _diaryId) ?? const [],
        today: diaryDate,
        onPartial: _showPartial,
      );
      if (_disposed) return true;
      _replaceStreaming(ChatMessage(ChatRole.assistant, reply.text));
      _streaming = null;
      _isMock = reply.isMock;
      _waiting = false;
      notifyListeners();
      Analytics.messageSent();
      return true;
    } on AiException catch (e) {
      if (_disposed) return true;
      _messages.removeWhere((m) => identical(m, _streaming));
      _streaming = null;
      _messages.remove(mine);
      // 첫 메시지를 보내지 못했으면 안내도 거둔다. 다시 보낼 때 한 번 더 보인다.
      if (first) {
        _messages.removeWhere((m) => identical(m, _notice));
        _notice = null;
      }
      _error = e.message;
      _waiting = false;
      notifyListeners();
      return false;
    }
  }

  /// 답이 만들어지는 대로 같은 자리의 말을 바꿔 보여 준다.
  void _showPartial(String text) {
    if (_disposed || !_waiting || text.trim().isEmpty) return;
    final next = ChatMessage(ChatRole.assistant, text);
    _replaceStreaming(next);
    _streaming = next;
    notifyListeners();
  }

  void _replaceStreaming(ChatMessage next) {
    final at = _messages.indexWhere((m) => identical(m, _streaming));
    if (at < 0) {
      _messages.add(next);
    } else {
      _messages[at] = next;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
