import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:night_call/models/story.dart';
import 'package:night_call/services/ai_service.dart';
import 'package:night_call/services/library.dart';
import 'package:night_call/services/look_images.dart';
import 'package:night_call/services/page_pictures.dart';
import 'package:night_call/services/picture_service.dart';

import 'support/fakes.dart' as fakes;

/// AI 그림 요청은 가짜 응답으로만 확인한다. 실제 그림 서버에는 요청하지 않는다.
void main() {
  final base = Uri.parse('http://127.0.0.1:8000');
  final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4, 5, 6]);
  final date = DateTime(2026, 12, 11);

  http.Response json(Object body, int status) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json'},
  );

  Future<Uint8List> make(http.Client client) =>
      HttpAiService(baseUrl: base, client: client).makePicture(
        sessionId: 's1',
        diaryId: 'diary_a',
        date: date,
        title: '바다',
        body: '바다에 갔어요',
        scene: const SceneSpec(
          description: '',
          background: 'beach',
          weather: 'sunny',
          objects: ['shell'],
        ),
      );

  test('글과 장면 낱말만 보내고 받은 그림을 돌려준다', () async {
    late http.Request seen;
    final bytes = await make(
      MockClient((request) async {
        seen = request;
        return json({
          'image': base64Encode(jpeg),
          'mime': 'image/jpeg',
          'session_id': 's1',
          'diary_id': 'diary_a',
          'date': '2026-12-11',
        }, 200);
      }),
    );
    expect(bytes, jpeg);
    expect(seen.url.path, '/api/picture');
    final sent = jsonDecode(utf8.decode(seen.bodyBytes)) as Map;
    expect(sent.keys.toSet(), {
      'session_id',
      'diary_id',
      'date',
      'title',
      'body',
      'scene',
    });
    expect((sent['scene'] as Map).keys.toSet(), {
      'background',
      'weather',
      'objects',
    });
  });

  for (final (code, status, kind) in [
    ('not_configured', 503, PictureFailure.notConfigured),
    ('limit', 429, PictureFailure.limit),
    ('timeout', 504, PictureFailure.timeout),
    ('bad_response', 502, PictureFailure.badResponse),
    ('unavailable', 502, PictureFailure.unavailable),
    ('busy', 429, PictureFailure.busy),
  ]) {
    test('서버의 $code 응답은 $kind 로 알린다', () async {
      await expectLater(
        make(
          MockClient((_) async => json({'error': '안내', 'code': code}, status)),
        ),
        throwsA(isA<PictureException>().having((e) => e.kind, 'kind', kind)),
      );
    });
  }

  test('다른 기록의 그림이나 그림이 아닌 응답은 쓰지 않는다', () async {
    await expectLater(
      make(
        MockClient(
          (_) async => json({
            'image': base64Encode(jpeg),
            'session_id': 's1',
            'diary_id': 'diary_b',
            'date': '2026-12-11',
          }, 200),
        ),
      ),
      throwsA(
        isA<PictureException>().having(
          (e) => e.kind,
          'kind',
          PictureFailure.badResponse,
        ),
      ),
    );
    await expectLater(
      make(
        MockClient(
          (_) async => json({
            'image': base64Encode(utf8.encode('hello world')),
            'session_id': 's1',
            'diary_id': 'diary_a',
            'date': '2026-12-11',
          }, 200),
        ),
      ),
      throwsA(isA<PictureException>()),
    );
  });

  test('서버에 닿지 못하면 연결 실패로 알린다', () async {
    await expectLater(
      make(MockClient((_) async => throw http.ClientException('down'))),
      throwsA(
        isA<PictureException>().having(
          (e) => e.kind,
          'kind',
          PictureFailure.connection,
        ),
      ),
    );
  });

  group('그림 저장', () {
    setUp(PagePictures.clear);

    test('기록에 붙인 그림만 남고, 바꾸면 앞 그림은 새 그림이 저장된 뒤 지워진다', () async {
      final images = MemoryLookImages();
      final library = Library(MemoryStore(), lookImages: images);
      await library.lookImagesReady;
      final first = (await library.savePicture(jpeg))!;
      final base = fakes.record(date: date);
      final record = DailyRecord(
        id: 'r1',
        date: date,
        page: base.page.copyWith(imageId: first),
        conversation: base.conversation,
        updatedAt: date,
      );
      expect(await library.save(record), isTrue);
      expect(PagePictures.of(first), jpeg);

      final second = (await library.savePicture(jpeg))!;
      // 저장하기 전에는 둘 다 있다.
      expect(PagePictures.of(first), isNotNull);
      expect(PagePictures.of(second), isNotNull);
      final current = library.recordById('r1')!;
      await library.save(
        current.withPage(current.page.copyWith(imageId: second), date),
      );
      await pumpEventQueue();
      expect(PagePictures.of(first), isNull);
      expect(PagePictures.of(second), jpeg);
      expect((await images.readAll()).keys, contains('picture:$second'));
      expect((await images.readAll()).keys, isNot(contains('picture:$first')));

      await library.delete('r1');
      await pumpEventQueue();
      expect(PagePictures.of(second), isNull);
    });

    test('쓰지 않기로 한 그림은 지우고, 기록에 붙은 그림은 지우지 않는다', () async {
      final library = Library(MemoryStore(), lookImages: MemoryLookImages());
      await library.lookImagesReady;
      final unused = (await library.savePicture(jpeg))!;
      await library.discardPicture(unused);
      expect(PagePictures.of(unused), isNull);
    });

    test('imageId 는 JSON 으로 오가고 그림 없이 둔 페이지는 보여 주지 않는다', () {
      final page = fakes.record(date: date).page.copyWith(imageId: 'pic_1');
      final back = StoryPage.fromJson(page.toJson());
      expect(back.imageId, 'pic_1');
      expect(back.copyWith(noPicture: true).shownImageId, isNull);
      expect(back.copyWith(clearImage: true).imageId, isNull);
    });
  });
}
