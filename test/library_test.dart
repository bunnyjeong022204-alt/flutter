import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/models/chat_message.dart';
import 'package:night_call/models/story.dart';
import 'package:night_call/services/library.dart';

import 'support/fakes.dart';

void main() {
  late MemoryStore store;
  late Library library;

  setUp(() {
    store = MemoryStore();
    library = Library(store);
  });

  test('저장한 글과 그림을 그대로 다시 읽는다', () async {
    final saved = record(date: DateTime(2026, 12, 1));
    await library.save(saved);

    final loaded = Library(store).records.single;

    expect(loaded.toJson(), saved.toJson());
    expect(loaded.page.scene.objects, saved.page.scene.objects);
    expect(loaded.page.seed, saved.page.seed);
  });

  test('한 날짜에는 한 페이지만 둔다', () async {
    await library.save(record(date: DateTime(2026, 12, 1), title: '첫째'));
    final other = record(date: DateTime(2026, 12, 1), title: '둘째');
    await library.save(
      DailyRecord(
        id: 'another',
        date: other.date,
        page: other.page,
        conversation: other.conversation,
        updatedAt: other.updatedAt,
      ),
    );

    expect(library.records.single.page.title, '둘째');
  });

  test('저장에 실패하면 이전 상태를 지킨다', () async {
    await library.save(record(date: DateTime(2026, 12, 1)));
    store.failWrites = true;

    expect(await library.save(record(date: DateTime(2026, 12, 2))), isFalse);
    expect(await library.delete(library.records.single.id), isFalse);
    expect(library.records, hasLength(1));
  });

  test('읽지 못한 항목은 건너뛰고 원본을 따로 남긴다', () {
    final good = record(date: DateTime(2026, 12, 1)).toJson();
    final raw = jsonEncode([
      good,
      {'id': 'broken'},
    ]);
    store.values['records.v1'] = raw;

    expect(Library(store).records, hasLength(1));
    expect(store.values['records.v1.unreadable'], raw);
  });

  test('모두 지우면 대화와 따로 남긴 원본도 지운다', () async {
    store.values['records.v1'] = '깨진 값';
    library = Library(store);
    await library.saveDraft(
      CallDraft(
        sessionId: 's',
        startedAt: DateTime(2026, 12, 1),
        messages: const [ChatMessage(ChatRole.user, '비밀 이야기')],
      ),
    );

    await library.deleteEverything();

    expect(store.values.values.join(), isNot(contains('비밀 이야기')));
    expect(store.values.values.join(), isNot(contains('깨진 값')));
  });

  test('보관하는 통화는 최근 것부터 정해진 수까지다', () async {
    for (var i = 0; i < Library.maxDrafts + 3; i++) {
      await library.saveDraft(
        CallDraft(
          sessionId: '$i',
          startedAt: DateTime(2026, 12, 1, 0, i),
          messages: const [ChatMessage(ChatRole.user, '말')],
        ),
      );
    }

    expect(library.drafts, hasLength(Library.maxDrafts));
    expect(library.drafts.first.sessionId, '${Library.maxDrafts + 2}');
  });
}
