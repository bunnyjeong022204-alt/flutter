import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../features/decorate/decor_choices.dart';
import '../models/chat_message.dart';
import '../models/story.dart';
import 'memory_recall.dart';
import 'picture_service.dart';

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
  /// 서버가 임시 응답 모드면 true. 연결하지 못하거나 서버가 AI를 쓸 수 없다고 알리면(키 없음, 무료 한도 등)
  /// 그 안내를 담은 [AiException].
  Future<bool> checkMockMode();

  /// 지금까지의 대화를 보내고 답을 받는다. 마지막 메시지는 사용자 것이어야 한다.
  /// [memories] 는 이 기기에서 고른 관련 지난 기록, [today] 는 이 대화의 날짜다.
  /// [onPartial] 이 있으면 답이 만들어지는 대로 지금까지의 답 전체를 알려 준다(미리 보기용).
  /// 돌려주는 [AiReply] 가 다듬어진 최종 답이다.
  Future<AiReply> sendMessage(
    String sessionId,
    List<ChatMessage> history, {
    List<MemorySnippet> memories = const [],
    DateTime? today,
    ValueChanged<String>? onPartial,
  });

  /// 끝난 통화로 글과 장면을 만든다. 사용자 말이 하나는 있어야 한다.
  Future<GeneratedPage> createPage(String sessionId, List<ChatMessage> history);

  /// 지금의 글을 읽고 장면을 다시 정한다.
  /// [decor] 는 다시 그리기 패널에서 고른 조건이다. 사진은 보내지 않는다.
  Future<GeneratedScene> createScene(
    String sessionId,
    String title,
    String body, {
    DecorChoices? decor,
  });
}

/// backend/app.py 와 통신한다.
class HttpAiService implements AiService, PictureMaker {
  HttpAiService({http.Client? client, Uri? baseUrl})
    : _client = client ?? http.Client(),
      _base = baseUrl ?? defaultBaseUrl();

  // 서버의 제한(app.py)보다 크게 보내지 않는다.
  /// 대화 답장에 보내는 말의 수. 넘치면 통화 첫 이야기 [chatHead] 개와 최근 말을 보낸다.
  static const maxChatMessages = 40;
  static const chatHead = 4;
  static const maxPageMessages = 120;
  static const maxBodyBytes = 200 * 1024;

  static const _configured = String.fromEnvironment('API_BASE_URL');
  static const _legacyConfigured = String.fromEnvironment('API_BASE');
  static const _connectMessage = '서버에 연결하지 못했어요. 서버가 켜져 있는지 확인해 주세요.';
  static const _pageMessage = '페이지를 만들지 못했어요. 다시 시도해 주세요.';

  /// Gemini 답장과 Render 무료 인스턴스의 기동 시간을 기다린다.
  static const chatTimeout = Duration(seconds: 200);

  final http.Client _client;
  final Uri _base;

  /// API_BASE_URL(또는 이전 API_BASE)을 지정하면 그 주소를 쓴다.
  /// 없으면 웹은 같은 출처, Android debug는 emulator 서버를 사용한다.
  static Uri defaultBaseUrl() {
    if (_configured.isNotEmpty) return Uri.parse(_configured);
    if (_legacyConfigured.isNotEmpty) return Uri.parse(_legacyConfigured);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return Uri.parse(
        kReleaseMode
            ? 'https://api-base-url-not-configured.invalid'
            : 'http://10.0.2.2:8000',
      );
    }
    return kIsWeb ? Uri.base : Uri.parse('http://127.0.0.1:8000');
  }

  @override
  Future<bool> checkMockMode() async {
    final data = await _request(
      () => _client.get(_base.resolve('/api/health')),
      timeout: const Duration(seconds: 90),
    );
    final mode = data['mode'];
    if (mode is! String) throw const AiException(_connectMessage);
    final notice = data['notice'];
    if (notice is String && notice.trim().isNotEmpty) throw AiException(notice);
    return mode == 'mock';
  }

  @override
  Future<AiReply> sendMessage(
    String sessionId,
    List<ChatMessage> history, {
    List<MemorySnippet> memories = const [],
    DateTime? today,
    ValueChanged<String>? onPartial,
  }) async {
    final body = encodeChat(
      sessionId,
      history,
      memories: memories,
      today: today,
      stream: onPartial != null,
    );
    final data = onPartial == null
        ? await _post('/api/chat', sessionId, body, timeout: chatTimeout)
        : await _stream('/api/chat', sessionId, body, onPartial).timeout(
            chatTimeout,
            onTimeout: () =>
                throw const AiException('응답이 너무 오래 걸려요. 다시 시도해 주세요.'),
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
    String body, {
    DecorChoices? decor,
  }) async {
    final request = {
      'session_id': sessionId,
      'messages': [ChatMessage(ChatRole.user, '$title\n$body').toJson()],
      'decor': ?decor?.toJson(),
    };
    final data = await _post(
      '/api/scene',
      sessionId,
      utf8.encode(jsonEncode(request)),
    );
    return GeneratedScene(
      _scene(data['scene']),
      isMock: data['mode'] == 'mock',
    );
  }

  /// AI 그림 요청이 오래 걸릴 때 기다리는 한도. 서버는 60초에 끊는다.
  static const pictureTimeout = Duration(seconds: 100);
  static const _pictureText = 1500;

  @override
  Future<Uint8List> makePicture({
    required String sessionId,
    required String diaryId,
    required DateTime date,
    required String title,
    required String body,
    SceneSpec? scene,
  }) async {
    // 글과 장면 낱말만 보낸다. 사진·사진 스티커·이 기기의 그림은 보내지 않는다.
    final trimmed = body.trim();
    final request = {
      'session_id': sessionId,
      'diary_id': diaryId,
      'date': dateKey(date),
      'title': title.trim().length > 80
          ? title.trim().substring(0, 80)
          : title.trim(),
      'body': trimmed.length > _pictureText
          ? trimmed.substring(0, _pictureText)
          : trimmed,
      if (scene != null)
        'scene': {
          'background': scene.background,
          'weather': scene.weather,
          'objects': scene.objects.take(12).toList(),
        },
    };
    final http.Response response;
    try {
      response = await _client
          .post(
            _base.resolve('/api/picture'),
            headers: const {'content-type': 'application/json'},
            body: utf8.encode(jsonEncode(request)),
          )
          .timeout(pictureTimeout);
    } on TimeoutException {
      throw const PictureException(
        PictureFailure.timeout,
        '그림을 만드는 데 너무 오래 걸려 멈췄어요. 잠시 뒤 다시 해 주세요.',
      );
    } on Exception {
      throw const PictureException(PictureFailure.connection, _connectMessage);
    }
    Map<String, dynamic> data = const {};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) data = decoded;
    } on FormatException {
      // 아래에서 상태로 안내한다.
    }
    if (response.statusCode != 200) {
      final error = data['error'];
      throw PictureException(switch (data['code']) {
        'not_configured' => PictureFailure.notConfigured,
        'limit' => PictureFailure.limit,
        'timeout' => PictureFailure.timeout,
        'busy' => PictureFailure.busy,
        'bad_response' => PictureFailure.badResponse,
        _ => PictureFailure.unavailable,
      }, error is String ? error : '그림을 만들지 못했어요. (${response.statusCode})');
    }
    // 다른 기록에 붙을 그림을 받지 않는다.
    if (data['session_id'] != sessionId ||
        data['diary_id'] != diaryId ||
        data['date'] != dateKey(date)) {
      throw const PictureException(
        PictureFailure.badResponse,
        '다른 기록의 그림이 와서 버렸어요. 다시 해 주세요.',
      );
    }
    final image = data['image'];
    Uint8List bytes;
    try {
      bytes = base64Decode(image is String ? image : '');
    } on FormatException {
      bytes = Uint8List(0);
    }
    if (!looksLikeImage(bytes)) {
      throw const PictureException(
        PictureFailure.badResponse,
        '그림 서버의 응답을 읽지 못했어요. 잠시 뒤 다시 해 주세요.',
      );
    }
    return bytes;
  }

  /// JPEG·PNG 머리인지 본다.
  static bool looksLikeImage(Uint8List bytes) =>
      bytes.length > 8 &&
      ((bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) ||
          (bytes[0] == 0x89 &&
              bytes[1] == 0x50 &&
              bytes[2] == 0x4E &&
              bytes[3] == 0x47));

  /// 대화 답장 요청. 상대가 먼저 건넨 인사는 빼고(서버도 버린다), 통화가 길면
  /// 처음 이야기와 최근 말을 남기고 그 사이를 덜어낸 뒤 덜어낸 수를 함께 보낸다.
  /// 그래서 긴 통화에서도 맨 처음 꺼낸 이야기를 상대가 잊지 않는다.
  /// backend/web/index.html 의 trimHistory 와 같은 규칙이다.
  @visibleForTesting
  static List<int> encodeChat(
    String sessionId,
    List<ChatMessage> history, {
    List<MemorySnippet> memories = const [],
    DateTime? today,
    bool stream = false,
  }) {
    final talk = history.skipWhile((m) => m.role != ChatRole.user).toList();
    final head = talk.length > maxChatMessages
        ? talk.take(chatHead).toList()
        : const <ChatMessage>[];
    var start = talk.length > maxChatMessages
        ? talk.length - (maxChatMessages - chatHead)
        : 0;
    while (true) {
      final sent = [...head, ...talk.skip(start)];
      final omitted = talk.length - sent.length;
      final bytes = utf8.encode(
        jsonEncode({
          'session_id': sessionId,
          'messages': [for (final m in sent) m.toJson()],
          if (omitted > 0) 'omitted': omitted,
          if (memories.isNotEmpty)
            'memories': [for (final m in memories) m.toJson()],
          if (today != null) 'today': dateKey(today),
          if (stream) 'stream': true,
        }),
      );
      if (bytes.length <= maxBodyBytes || start >= talk.length - 1) {
        return bytes;
      }
      start++;
    }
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
    List<int> body, {
    Duration timeout = const Duration(seconds: 120),
  }) async {
    final data = await _request(
      () => _client.post(
        _base.resolve(path),
        headers: const {'content-type': 'application/json'},
        body: body,
      ),
      timeout: timeout,
    );
    if (data['session_id'] != sessionId) {
      throw const AiException('다른 대화의 응답이 와서 버렸어요. 다시 시도해 주세요.');
    }
    return data;
  }

  /// 답을 한 줄에 JSON 하나씩 받는다(서버의 stream 응답). {"delta"} 를 이어 붙여 알려 주고,
  /// 마지막의 {"reply"} 를 돌려준다. 중간에 {"error"} 가 오면 그 안내로 실패한다.
  Future<Map<String, dynamic>> _stream(
    String path,
    String sessionId,
    List<int> body,
    ValueChanged<String> onPartial,
  ) async {
    final request = http.Request('POST', _base.resolve(path))
      ..headers['content-type'] = 'application/json'
      ..bodyBytes = body;
    final http.StreamedResponse response;
    try {
      response = await _client.send(request);
    } on Exception {
      throw const AiException(_connectMessage);
    }
    if (response.statusCode != 200) {
      // 첫 조각 전에 난 오류는 평소와 같은 JSON 오류다.
      Map<String, dynamic> data = const {};
      try {
        final decoded = jsonDecode(
          utf8.decode(await response.stream.toBytes()),
        );
        if (decoded is Map<String, dynamic>) data = decoded;
      } on Exception {
        // 아래에서 상태 코드로 안내한다.
      }
      final error = data['error'];
      throw AiException(
        error is String ? error : '서버 오류 (${response.statusCode})',
      );
    }
    final text = StringBuffer();
    try {
      await for (final line
          in response.stream
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        if (line.trim().isEmpty) continue;
        final item = jsonDecode(line);
        if (item is! Map<String, dynamic>) continue;
        final error = item['error'];
        if (error is String) throw AiException(error);
        final delta = item['delta'];
        if (delta is String) {
          text.write(delta);
          onPartial(previewText(text.toString()));
          continue;
        }
        if (item.containsKey('reply')) {
          if (item['session_id'] != sessionId) {
            throw const AiException('다른 대화의 응답이 와서 버렸어요. 다시 시도해 주세요.');
          }
          return item;
        }
      }
    } on AiException {
      rethrow;
    } on Exception {
      throw const AiException(_connectMessage);
    }
    throw const AiException('답이 끝까지 오지 않았어요. 다시 시도해 주세요.');
  }

  /// 만드는 중인 답을 보여 줄 때 작은 모델이 붙이는 강조 기호를 뺀다. 최종 답은 서버가 다듬는다.
  @visibleForTesting
  static String previewText(String raw) =>
      raw.replaceAll('**', '').replaceAll('__', '').trimLeft();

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
