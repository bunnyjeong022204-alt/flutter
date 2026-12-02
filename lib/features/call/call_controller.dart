import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../models/chat_message.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';

/// 통화마다 다른 번호. 지난 통화의 응답을 가려낸다.
String newSessionId(DateTime at) =>
    '${at.millisecondsSinceEpoch.toRadixString(36)}-'
    '${Random().nextInt(0x7fffffff).toRadixString(36)}';

/// 통화 한 건의 상태.
class CallController extends ChangeNotifier {
  CallController(this._ai, {DateTime Function()? clock, String? sessionId})
    : _clock = clock ?? DateTime.now {
    _startedAt = _clock();
    this.sessionId = sessionId ?? newSessionId(_startedAt);
    _messages.addAll([
      for (final line in openingLines) ChatMessage(ChatRole.assistant, line),
    ]);
  }

  /// backend/prompts.py 의 OPENING_LINES 와 같다.
  static const openingLines = ['여보세요? 오늘 하루는 어떠셨어요?', '오늘 있었던 일을 적어봐요.'];

  final AiService _ai;
  final DateTime Function() _clock;

  late final String sessionId;
  final List<ChatMessage> _messages = [];
  late final DateTime _startedAt;
  bool _waiting = false;
  bool _isMock = false;
  String? _error;

  /// 통화 화면을 벗어난 뒤에 도착한 응답은 버린다.
  bool _disposed = false;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  DateTime get startedAt => _startedAt;
  bool get waiting => _waiting;
  bool get isMock => _isMock;
  String? get error => _error;
  Duration get elapsed => _clock().difference(_startedAt);

  /// 지금까지의 통화 내용.
  CallDraft snapshot() => CallDraft(
    sessionId: sessionId,
    startedAt: _startedAt,
    messages: messages,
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

    final mine = ChatMessage(ChatRole.user, text);
    _messages.add(mine);
    _waiting = true;
    _error = null;
    notifyListeners();

    try {
      final reply = await _ai.sendMessage(sessionId, messages);
      if (_disposed) return true;
      _messages.add(ChatMessage(ChatRole.assistant, reply.text));
      _isMock = reply.isMock;
      _waiting = false;
      notifyListeners();
      return true;
    } on AiException catch (e) {
      if (_disposed) return true;
      _messages.remove(mine);
      _error = e.message;
      _waiting = false;
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
