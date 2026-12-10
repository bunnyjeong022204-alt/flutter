import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/models/chat_message.dart';
import 'package:night_call/models/diary.dart';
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

    // 다이어리를 정하지 않고 저장한 기록은 기본 다이어리에 든다.
    expect(loaded.toJson(), saved.inDiary(Diary.defaultId).toJson());
    expect(loaded.page.scene.objects, saved.page.scene.objects);
    expect(loaded.page.seed, saved.page.seed);
  });

  test('예전 기록은 기존 갱신 시각을 최초 작성 시각으로 이어받는다', () {
    final legacy = record(date: DateTime(2026, 11, 25)).toJson()
      ..remove('createdAt');

    final loaded = DailyRecord.fromJson(legacy);

    expect(loaded.firstSavedAt, loaded.updatedAt);
    expect(loaded.toJson()['createdAt'], loaded.updatedAt.toIso8601String());
  });

  test('기록 날짜와 통화 시작 날짜를 따로 보관한다', () {
    final startedAt = DateTime(2026, 12, 2, 21);
    final draft = CallDraft(
      sessionId: 'past-entry',
      startedAt: startedAt,
      messages: const [ChatMessage(ChatRole.user, '지난주 이야기')],
    ).withDiaryDate(DateTime(2026, 11, 25, 14));

    final loaded = CallDraft.fromJson(draft.toJson());
    final legacy = CallDraft.fromJson(draft.toJson()..remove('diaryDate'));

    expect(loaded.startedAt, startedAt);
    expect(loaded.targetDate, DateTime(2026, 11, 25));
    expect(legacy.targetDate, DateTime(2026, 12, 2));
  });

  test('과거 페이지를 고쳐도 최초 작성 시각과 일기 날짜를 유지한다', () async {
    final date = DateTime(2026, 11, 25);
    final createdAt = DateTime(2026, 12, 2, 21);
    final original = record(date: date);
    await library.save(
      DailyRecord(
        id: original.id,
        date: original.date,
        page: original.page,
        conversation: original.conversation,
        updatedAt: createdAt,
        createdAt: createdAt,
      ),
    );

    final editedAt = DateTime(2026, 12, 3, 8);
    final current = library.recordOn(date)!;
    await library.save(
      current.withPage(current.page.copyWith(body: '고친 이야기'), editedAt),
    );

    final edited = library.recordOn(date)!;
    expect(edited.date, date);
    expect(edited.page.body, '고친 이야기');
    expect(edited.firstSavedAt, createdAt);
    expect(edited.updatedAt, editedAt);
  });

  test('한 날짜에는 기록을 하나만 두고, 같은 날짜의 새 기록은 받지 않는다', () async {
    await library.save(record(date: DateTime(2026, 12, 1), title: '첫째'));
    final other = record(date: DateTime(2026, 12, 1), title: '둘째');
    final saved = await library.save(
      DailyRecord(
        id: 'another',
        date: other.date,
        page: other.page,
        conversation: other.conversation,
        updatedAt: other.updatedAt,
      ),
    );

    expect(saved, isFalse);
    expect(library.records.single.page.title, '첫째');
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
