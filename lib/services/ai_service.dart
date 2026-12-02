import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/chat_message.dart';
import '../models/story.dart';

class AiReply {
  const AiReply(this.text, {required this.isMock});

  final String text;

  /// 서버가 실제 AI 대신 임시 응답을 돌려준 경우.
  final bool isMock;
}

/// 통화에서 만든 글과 장면.
class GeneratedPage {
  const GeneratedPage({
    required this.title,
    required this.body,
    required this.scene,
    required this.isMock,
    this.supportNotice,
  });

  final String title;
  final String body;
  final SceneSpec scene;
  final bool isMock;
  final String? supportNotice;
}

class GeneratedScene {
  const GeneratedScene(this.scene, {required this.isMock});

  final SceneSpec scene;
  final bool isMock;
}

/// 사용자에게 그대로 보여줄 수 있는 짧은 안내만 담는다.
class AiException implements Exception {
  const AiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 화면 코드는 이 인터페이스만 안다. AI를 바꿀 때는 구현만 교체한다.
/// [sessionId] 는 통화마다 다르며, 다른 통화의 응답은 받아들이지 않는다.
abstract interface class AiService {
  /// 서버가 임시 응답 모드면 true. 연결하지 못하면 [AiException].
  Future<bool> checkMockMode();

  /// 지금까지의 대화를 보내고 답을 받는다. 마지막 메시지는 사용자 것이어야 한다.
  Future<AiReply> sendMessage(String sessionId, List<ChatMessage> history);

  /// 끝난 통화로 글과 장면을 만든다. 사용자 말이 하나는 있어야 한다.
  Future<GeneratedPage> createPage(String sessionId, List<ChatMessage> history);

  /// 지금의 글을 읽고 장면을 다시 정한다.
  Future<GeneratedScene> createScene(
    String sessionId,
    String title,
    String body,
  );
}

/// backend/app.py 와 통신한다.
class HttpAiService implements AiService {
  HttpAiService({http.Client? client, Uri? baseUrl})
    : _client = client ?? http.Client(),
      _base = baseUrl ?? defaultBaseUrl();

  // 서버의 제한(app.py)보다 크게 보내지 않는다.
  static const maxChatMessages = 30;
  static const maxPageMessages = 120;
  static const maxBodyBytes = 200 * 1024;

  static const _configured = String.fromEnvironment('API_BASE');
  static const _connectMessage = '서버에 연결하지 못했어요. 서버가 켜져 있는지 확인해 주세요.';
  static const _pageMessage = '페이지를 만들지 못했어요. 다시 시도해 주세요.';

  final http.Client _client;
  final Uri _base;

  /// `--dart-define=API_BASE=...` 가 있으면 그 주소를 쓴다.
  /// 없으면 웹은 화면을 내려준 서버, 그 밖에는 로컬 서버를 쓴다.
  static Uri defaultBaseUrl() {
    if (_configured.isNotEmpty) return Uri.parse(_configured);
    return kIsWeb ? Uri.base : Uri.parse('http://127.0.0.1:8000');
  }

  @override
  Future<bool> checkMockMode() async {
    final data = await _request(
      () => _client.get(_base.resolve('/api/health')),
      timeout: const Duration(seconds: 8),
    );
    final mode = data['mode'];
    if (mode is! String) throw const AiException(_connectMessage);
    return mode == 'mock';
  }

  @override
  Future<AiReply> sendMessage(
    String sessionId,
    List<ChatMessage> history,
  ) async {
    final data = await _post(
      '/api/chat',
      sessionId,
      encodeHistory(sessionId, history, maxChatMessages),
    );
    final reply = data['reply'];
    if (reply is! String || reply.trim().isEmpty) {
      throw const AiException('빈 응답이 왔어요. 다시 시도해 주세요.');
    }
    return AiReply(reply, isMock: data['mode'] == 'mock');
  }

  @override
  Future<GeneratedPage> createPage(
    String sessionId,
    List<ChatMessage> history,
  ) async {
    final data = await _post(
      '/api/page',
      sessionId,
      encodeHistory(sessionId, history, maxPageMessages),
    );
    final title = data['title'];
    final body = data['body'];
    final support = data['support'];
    if (title is! String || body is! String || body.trim().isEmpty) {
      throw const AiException(_pageMessage);
    }
    return GeneratedPage(
      title: title,
      body: body,
      scene: _scene(data['scene']),
      isMock: data['mode'] == 'mock',
      supportNotice: support is String ? support : null,
    );
  }

  @override
  Future<GeneratedScene> createScene(
    String sessionId,
    String title,
    String body,
  ) async {
    final data = await _post(
      '/api/scene',
      sessionId,
      encodeHistory(sessionId, [
        ChatMessage(ChatRole.user, '$title\n$body'),
      ], 1),
    );
    return GeneratedScene(
      _scene(data['scene']),
      isMock: data['mode'] == 'mock',
    );
  }

  /// 통화가 길어져도 요청이 거절되지 않도록 오래된 말부터 덜어낸다.
  @visibleForTesting
  static List<int> encodeHistory(
    String sessionId,
    List<ChatMessage> history,
    int limit,
  ) {
    var start = history.length > limit ? history.length - limit : 0;
    while (true) {
      final bytes = utf8.encode(
        jsonEncode({
          'session_id': sessionId,
          'messages': [for (final m in history.skip(start)) m.toJson()],
        }),
      );
      if (bytes.length <= maxBodyBytes || start >= history.length - 1) {
        return bytes;
      }
      start++;
    }
  }

  static SceneSpec _scene(Object? json) {
    if (json is Map<String, dynamic> &&
        json['background'] is String &&
        json['weather'] is String &&
        json['objects'] is List) {
      return SceneSpec.fromJson(json);
    }
    throw const AiException(_pageMessage);
  }

  Future<Map<String, dynamic>> _post(
    String path,
    String sessionId,
    List<int> body,
  ) async {
    final data = await _request(
      () => _client.post(
        _base.resolve(path),
        headers: const {'content-type': 'application/json'},
        body: body,
      ),
      timeout: const Duration(seconds: 45),
    );
    if (data['session_id'] != sessionId) {
      throw const AiException('다른 통화의 응답이 와서 버렸어요. 다시 시도해 주세요.');
    }
    return data;
  }

  Future<Map<String, dynamic>> _request(
    Future<http.Response> Function() send, {
    required Duration timeout,
  }) async {
    final http.Response response;
    try {
      response = await send().timeout(timeout);
    } on TimeoutException {
      throw const AiException('응답이 너무 오래 걸려요. 다시 시도해 주세요.');
    } on Exception {
      throw const AiException(_connectMessage);
    }

    Map<String, dynamic> data = const {};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) data = decoded;
    } on FormatException {
      // 아래에서 상태 코드로 안내한다.
    }
    if (response.statusCode != 200) {
      final error = data['error'];
      throw AiException(
        error is String ? error : '서버 오류 (${response.statusCode})',
      );
    }
    return data;
  }
}
