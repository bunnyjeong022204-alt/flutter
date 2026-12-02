import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:night_call/models/chat_message.dart';
import 'package:night_call/services/ai_service.dart';

void main() {
  final base = Uri.parse('http://127.0.0.1:8000');
  const history = [ChatMessage(ChatRole.user, '안녕하세요')];

  http.Response json(Object body, int status) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json'},
  );

  HttpAiService serving(Object body, [int status = 200]) => HttpAiService(
    baseUrl: base,
    client: MockClient((_) async => json(body, status)),
  );

  Matcher fails([String? message]) {
    var matcher = isA<AiException>();
    if (message != null) {
      matcher = matcher.having((e) => e.message, 'message', message);
    }
    return throwsA(matcher);
  }

  test('통화 번호와 함께 보내고 한글 답을 읽는다', () async {
    late http.Request seen;
    final service = HttpAiService(
      baseUrl: base,
      client: MockClient((request) async {
        seen = request;
        return json({
          'reply': '네, 듣고 있어요.',
          'mode': 'mock',
          'session_id': 's1',
        }, 200);
      }),
    );

    final reply = await service.sendMessage('s1', history);

    expect(seen.url.path, '/api/chat');
    expect(jsonDecode(utf8.decode(seen.bodyBytes)), {
      'session_id': 's1',
      'messages': [
        {'role': 'user', 'content': '안녕하세요'},
      ],
    });
    expect(reply.text, '네, 듣고 있어요.');
    expect(reply.isMock, isTrue);
  });

  test('다른 통화의 응답은 받지 않는다', () {
    expect(
      serving({'reply': '지난 답', 'session_id': 'old'})
          .sendMessage('new', history),
      fails(),
    );
  });

  test('페이지와 장면을 읽는다', () async {
    final scene = {
      'description': '카페',
      'background': 'cafe',
      'weather': 'clear',
      'objects': ['person', 'cup'],
    };
    final page = await serving({
      'title': '커피',
      'body': '커피를 마셨다.',
      'scene': scene,
      'mode': 'live',
      'session_id': 's',
    }).createPage('s', history);
    expect(page.title, '커피');
    expect(page.scene.objects, ['person', 'cup']);
    expect(page.supportNotice, isNull);
    expect(page.isMock, isFalse);

    final made = await serving({'scene': scene, 'session_id': 's'})
        .createScene('s', '커피', '커피를 마셨다.');
    expect(made.scene.background, 'cafe');
  });

  test('모르는 형식의 페이지는 안내 문구로 바꾼다', () {
    expect(
      serving({'title': 'x', 'session_id': 's'}).createPage('s', history),
      fails(),
    );
  });

  test('서버의 안내 문구를 전달한다', () {
    expect(
      serving({'error': '요청이 너무 잦아요.'}, 429).sendMessage('s', history),
      fails('요청이 너무 잦아요.'),
    );
  });

  test('연결 실패를 안내 문구로 바꾼다', () {
    final service = HttpAiService(
      baseUrl: base,
      client: MockClient((_) async => throw http.ClientException('refused')),
    );

    expect(service.sendMessage('s', history), fails());
  });

  test('긴 통화는 최근 말만 크기 제한 안에서 보낸다', () {
    final long = [
      for (var i = 0; i < 200; i++)
        ChatMessage(ChatRole.user, '$i ${'가' * 1900}'),
    ];

    final bytes = HttpAiService.encodeHistory(
      's',
      long,
      HttpAiService.maxPageMessages,
    );
    final sent = (jsonDecode(utf8.decode(bytes)) as Map)['messages'] as List;

    expect(bytes.length, lessThanOrEqualTo(HttpAiService.maxBodyBytes));
    expect(sent.length, lessThanOrEqualTo(HttpAiService.maxPageMessages));
    expect((sent.last as Map)['content'], startsWith('199 '));
  });
}
