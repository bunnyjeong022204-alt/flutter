import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:night_call/features/call/call_controller.dart';
import 'package:night_call/models/chat_message.dart';
import 'package:night_call/services/ai_service.dart';

import 'support/fakes.dart';

void main() {
  final base = Uri.parse('http://127.0.0.1:8000');
  const history = [ChatMessage(ChatRole.user, '공원에서 산책했어')];

  HttpAiService streaming(List<Object> lines, {int status = 200}) =>
      HttpAiService(
        baseUrl: base,
        client: MockClient.streaming((request, body) async {
          final sent = jsonDecode(utf8.decode(await body.toBytes()));
          expect(sent['stream'], isTrue);
          return http.StreamedResponse(
            Stream.fromIterable([
              for (final line in lines) utf8.encode('${jsonEncode(line)}\n'),
            ]),
            status,
          );
        }),
      );

  test('답이 만들어지는 대로 알려 주고 마지막 답을 돌려준다', () async {
    final seen = <String>[];
    final reply = await streaming([
      {'delta': '**산책'},
      {'delta': '** 좋았겠어요.'},
      {'reply': '산책 좋았겠어요.', 'mode': 'local', 'session_id': 's1'},
    ]).sendMessage('s1', history, onPartial: seen.add);

    expect(seen, ['산책', '산책 좋았겠어요.']);
    expect(reply.text, '산책 좋았겠어요.');
    expect(reply.isMock, isFalse);
  });

  test('중간 오류, 다른 통화, 끊긴 답은 안내와 함께 실패한다', () async {
    expect(
      streaming([
        {'delta': '산'},
        {'error': '로컬 AI의 답이 너무 오래 걸려요.'},
      ]).sendMessage('s1', history, onPartial: (_) {}),
      throwsA(
        isA<AiException>().having(
          (e) => e.message,
          'message',
          '로컬 AI의 답이 너무 오래 걸려요.',
        ),
      ),
    );
    expect(
      streaming([
        {'reply': '네', 'mode': 'local', 'session_id': 'old'},
      ]).sendMessage('s1', history, onPartial: (_) {}),
      throwsA(isA<AiException>()),
    );
    expect(
      streaming([
        {'delta': '산'},
      ]).sendMessage('s1', history, onPartial: (_) {}),
      throwsA(isA<AiException>()),
    );
    expect(
      streaming([
        {'error': 'Gemini 응답을 받지 못했어요.'},
      ], status: 503).sendMessage('s1', history, onPartial: (_) {}),
      throwsA(
        isA<AiException>().having(
          (e) => e.message,
          'message',
          'Gemini 응답을 받지 못했어요.',
        ),
      ),
    );
  });

  test('만드는 중인 답은 화면에만 보이고 보관하지 않으며, 마지막 답으로 바뀐다', () async {
    final ai = FakeAi();
    final call = CallController(ai);
    final sending = call.send('공원에서 산책했어');
    await Future<void>.delayed(Duration.zero);

    final onPartial = ai.partials.single!;
    onPartial('산책');
    final growing = call.messages.last;
    expect(growing.text, '산책');
    onPartial('산책 좋았겠어요');
    expect(call.messages.last.text, '산책 좋았겠어요');
    expect(call.messages.where((m) => m.role == ChatRole.user), hasLength(1));
    // 보낸 말, 첫 메시지 안내, 만드는 중인 답
    expect(call.messages.length, CallController.openingLines.length + 3);
    // 보관하는 대화에는 만드는 중인 답이 없다.
    expect(
      call.snapshot().messages.length,
      CallController.openingLines.length + 1,
    );

    ai.reply('산책 좋았겠어요.');
    await sending;
    expect(call.messages.last.text, '산책 좋았겠어요.');
    expect(call.messages.length, CallController.openingLines.length + 3);
    expect(
      call.snapshot().messages.length,
      CallController.openingLines.length + 2,
    );
  });

  test('답을 받지 못하면 만드는 중인 답과 보낸 말을 함께 거둔다', () async {
    final ai = FakeAi();
    final call = CallController(ai);
    final sending = call.send('공원에서 산책했어');
    await Future<void>.delayed(Duration.zero);
    ai.partials.single!('산책');

    ai.fail('로컬 AI의 답이 너무 오래 걸려요.');
    expect(await sending, isFalse);
    expect(call.messages.length, CallController.openingLines.length);
    expect(call.error, '로컬 AI의 답이 너무 오래 걸려요.');
  });

  test('첫 메시지를 보내면 AI 서버 대기 안내가 바로 한 번만 보이고, AI 요청·보관에는 들어가지 않는다', () async {
    final ai = FakeAi();
    final call = CallController(ai);
    final sending = call.send('공원에서 산책했어');
    // 답을 기다리는 동안 바로 보인다.
    expect(call.messages.last.text, CallController.wakeNotice);
    expect(CallController.wakeNotice, contains('최대 1분 정도 걸릴 수 있어요'));
    await Future<void>.delayed(Duration.zero);
    expect(
      ai.requests.single.map((m) => m.text),
      isNot(contains(CallController.wakeNotice)),
    );
    ai.reply('산책 좋았겠어요.');
    await sending;
    expect(
      call.snapshot().messages.map((m) => m.text),
      isNot(contains(CallController.wakeNotice)),
    );

    final next = call.send('저녁도 먹었어');
    await Future<void>.delayed(Duration.zero);
    ai.reply('맛있었겠어요.');
    await next;
    expect(
      call.messages.where((m) => m.text == CallController.wakeNotice),
      hasLength(1),
    );
    expect(
      ai.requests.last.map((m) => m.text),
      isNot(contains(CallController.wakeNotice)),
    );
  });

  test('첫 메시지를 보내지 못하면 안내도 거두고, 다시 보낼 때 한 번 보인다', () async {
    final ai = FakeAi();
    final call = CallController(ai);
    final sending = call.send('공원에서 산책했어');
    await Future<void>.delayed(Duration.zero);
    ai.fail('로컬 AI의 답이 너무 오래 걸려요.');
    expect(await sending, isFalse);
    expect(
      call.messages.where((m) => m.text == CallController.wakeNotice),
      isEmpty,
    );
    final again = call.send('공원에서 산책했어');
    expect(call.messages.last.text, CallController.wakeNotice);
    await Future<void>.delayed(Duration.zero);
    ai.reply('좋았겠어요.');
    await again;
  });
}
