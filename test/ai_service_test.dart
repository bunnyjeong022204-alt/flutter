import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:night_call/models/chat_message.dart';
import 'package:night_call/services/ai_service.dart';
import 'package:night_call/services/memory_recall.dart';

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

  Map<String, dynamic> chatBody(List<ChatMessage> history) =>
      jsonDecode(utf8.decode(HttpAiService.encodeChat('s', history)))
          as Map<String, dynamic>;

  List<ChatMessage> turns(int count, {int size = 10}) => [
    const ChatMessage(ChatRole.assistant, '여보세요? 오늘 하루는 어떠셨어요?'),
    for (var i = 0; i < count; i++)
      ChatMessage(
        i.isEven ? ChatRole.user : ChatRole.assistant,
        '$i ${'가' * size}',
      ),
  ];

  test('짧은 통화는 인사만 빼고 모두 보낸다', () {
    final body = chatBody(turns(9));
    final sent = body['messages'] as List;
    expect(sent.length, 9);
    expect((sent.first as Map)['role'], 'user');
    expect(body.containsKey('omitted'), isFalse);
  });

  test('긴 통화는 처음 이야기와 최근 말을 보내고 덜어낸 수를 알린다', () {
    final body = chatBody(turns(101));
    final sent = (body['messages'] as List).cast<Map>();

    expect(sent.length, HttpAiService.maxChatMessages);
    expect(sent.first['content'], startsWith('0 '));
    expect(sent[HttpAiService.chatHead - 1]['content'], startsWith('3 '));
    expect(sent.last['content'], startsWith('100 '));
    expect(body['omitted'], 101 - HttpAiService.maxChatMessages);
  });

  test('아주 긴 말이 많아도 처음 이야기는 남기고 크기 제한을 지킨다', () {
    final bytes = HttpAiService.encodeChat('s', turns(61, size: 1900));
    final body = jsonDecode(utf8.decode(bytes)) as Map;
    final sent = (body['messages'] as List).cast<Map>();

    expect(bytes.length, lessThanOrEqualTo(HttpAiService.maxBodyBytes));
    expect(sent.first['content'], startsWith('0 '));
    expect(sent.last['content'], startsWith('60 '));
    expect(body['omitted'], 61 - sent.length);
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

  test('답장 요청에 관련 기록과 대화 날짜를 담고, 없으면 넣지 않는다', () {
    final memory = MemorySnippet(
      date: DateTime(2026, 12, 2),
      title: '면접 준비',
      text: '내일 면접이 있다.',
    );
    final withMemory = jsonDecode(
      utf8.decode(
        HttpAiService.encodeChat(
          's',
          history,
          memories: [memory],
          today: DateTime(2026, 12, 3, 21, 5),
        ),
      ),
    );
    expect(withMemory['memories'], [
      {'date': '2026-12-02', 'title': '면접 준비', 'text': '내일 면접이 있다.'},
    ]);
    expect(withMemory['today'], '2026-12-03');
    final plain = jsonDecode(
      utf8.decode(HttpAiService.encodeChat('s', history)),
    );
    expect(plain.containsKey('memories'), isFalse);
    expect(plain.containsKey('today'), isFalse);
  });

  test('AI를 쓸 수 없다는 서버 안내를 그대로 전한다', () {
    const off = 'Gemini 무료 사용 한도에 닿아 AI 답변 요청을 멈췄어요.';
    expect(
      serving({'ok': true, 'mode': 'gemini-free', 'notice': off})
          .checkMockMode(),
      fails(off),
    );
    expect(
      serving({'ok': true, 'mode': 'gemini-free'}).checkMockMode(),
      completion(isFalse),
    );
  });

  test('서버가 답장을 못 만들면 서버의 한국어 안내를 보여 준다', () {
    const down = 'Gemini 응답을 받지 못했어요. 쓴 글은 입력창에 그대로 있어요.';
    expect(
      serving({'error': down}, 503).sendMessage('s', history),
      fails(down),
    );
  });
}
