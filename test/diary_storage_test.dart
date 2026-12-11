import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/models/diary.dart';
import 'package:night_call/models/story.dart';
import 'package:night_call/models/volume.dart';
import 'package:night_call/services/library.dart';

import 'support/fakes.dart';

/// 여러 다이어리 지원 1단계(2026-12-10): 다이어리별 기록 저장과 기존 기록 이전.
void main() {
  late MemoryStore store;

  Map<String, dynamic> diariesJson() =>
      jsonDecode(store.values['diaries.v1']!) as Map<String, dynamic>;

  List<Map<String, dynamic>> storedRecords() => [
    for (final r in jsonDecode(store.values['records.v1']!) as List)
      r as Map<String, dynamic>,
  ];

  /// 다이어리가 생기기 전의 기록 원본. 지금 모델에 있는 정보를 모두 담는다.
  Map<String, dynamic> legacyRecord(String id, String date) => {
    ...record(date: DateTime.parse(date)).toJson(),
    'id': id,
    'createdAt': '2026-11-01T09:00:00.000',
    'additions': ['덧붙인 글'],
    'originalEdit': '고친 원문',
    'pageDecor': {
      'photo': {'x': 0.1, 'y': 0.2, 'w': 0.5, 'ar': 1.5},
      'strokes': <Object>[],
    },
  };

  setUp(() {
    store = MemoryStore();
  });

  group('기존 데이터 이전', () {
    setUp(() {
      store.values['records.v1'] = jsonEncode([
        legacyRecord('record_a', '2026-11-20'),
        legacyRecord('record_b', '2026-11-21'),
      ]);
      store.values['diary.settings.v1'] = jsonEncode({
        'diary': '나의 여름',
        'journalSource': 'ai',
        'journal': '하루 노트',
      });
      store.values['garden.volume.v1'] = jsonEncode({
        'current': {'number': 1, 'start': '2026-11-01', 'period': '30d'},
        'next': '6m',
        'enabled': true,
      });
      store.values['journal.photo.v1.record_a'] = 'cGhvdG8=';
      store.values['drafts.v1'] = jsonEncode([
        CallDraft(
          sessionId: 'draft-1',
          startedAt: DateTime(2026, 12, 1),
          messages: const [],
        ).toJson(),
      ]);
    });

    test('기존 기록은 모두 기본 다이어리 하나로 옮기고 내용은 그대로다', () async {
      final before = jsonDecode(store.values['records.v1']!) as List;
      final library = Library(store);
      await library.migrated;

      expect(library.diaries, hasLength(1));
      expect(library.defaultDiaryId, Diary.defaultId);
      expect(diariesJson()['version'], Library.diariesVersion);
      // 기록 원본에는 diaryId 만 더해졌고 다른 값은 한 글자도 바뀌지 않았다.
      final after = storedRecords();
      for (var i = 0; i < before.length; i++) {
        expect(after[i]['diaryId'], Diary.defaultId);
        expect({...after[i]}..remove('diaryId'), before[i]);
      }
      expect(library.records.map((r) => r.id), ['record_a', 'record_b']);
      final a = library.recordById('record_a')!;
      expect(a.firstSavedAt, DateTime(2026, 11, 1, 9));
      expect(a.additions, ['덧붙인 글']);
      expect(a.originalEdit, '고친 원문');
      expect(a.pageDecor!.photos.single.width, 0.5);
      // 사진, 대화 초안, 다른 설정은 그대로다.
      expect(library.photosFor(a), hasLength(1));
      expect(library.drafts.single.sessionId, 'draft-1');
      expect(library.journalShowsOriginal, isFalse);
    });

    test('예전 다이어리 이름과 챕터 정보를 기본 다이어리에 보존한다', () async {
      final library = Library(store);
      await library.migrated;

      expect(library.diaryLabel, '나의 여름');
      expect(library.diaries.single.name, '나의 여름');
      expect(library.volume!.start, DateTime(2026, 11, 1));
      expect(library.nextPeriod, VolumePeriod.months6);
      expect(library.chaptersOn, isTrue);
      // 원래 키는 지우지 않는다.
      expect(store.values['garden.volume.v1'], contains('2026-11-01'));
      expect(store.values['diary.settings.v1'], contains('나의 여름'));
    });

    test('앱을 다시 열어도 다이어리와 기록이 늘지 않는다', () async {
      await Library(store).migrated;
      final once = store.values['records.v1'];
      final diaries = store.values['diaries.v1'];

      for (var i = 0; i < 3; i++) {
        final again = Library(store);
        await again.migrated;
        expect(again.diaries, hasLength(1));
        expect(again.records, hasLength(2));
      }
      expect(store.values['records.v1'], once);
      expect(store.values['diaries.v1'], diaries);
    });

    test('다이어리 목록만 저장되고 기록 이전이 실패했던 상태에서 다시 열면 중복 없이 마친다', () async {
      // 지난 실행에서 다이어리 목록은 썼지만 기록은 쓰지 못한 상태.
      store.values['diaries.v1'] = jsonEncode({
        'version': 1,
        'diaries': [
          {'id': Diary.defaultId, 'name': '나의 여름'},
        ],
      });
      final library = Library(store);
      // 옮기기 전에도 기록은 기본 다이어리에 보인다.
      expect(library.records, hasLength(2));
      await library.migrated;

      expect(library.diaries, hasLength(1));
      expect(storedRecords().map((r) => r['diaryId']), [
        Diary.defaultId,
        Diary.defaultId,
      ]);
    });

    test('저장이 모두 실패해도 기존 기록은 그대로이고 기본 다이어리로 보인다', () async {
      store.failWrites = true;
      final original = store.values['records.v1'];
      final library = Library(store);
      await library.migrated;

      expect(store.values['records.v1'], original);
      expect(store.values.containsKey('diaries.v1'), isFalse);
      expect(library.records, hasLength(2));
      expect(library.diaryLabel, '나의 여름');
    });

    test('읽지 못한 기록이 섞여 있으면 기록을 다시 쓰지 않는다', () async {
      final raw = jsonEncode([
        legacyRecord('record_a', '2026-11-20'),
        {'id': 'broken'},
      ]);
      store.values['records.v1'] = raw;
      final library = Library(store);
      await library.migrated;

      expect(store.values['records.v1'], raw);
      expect(store.values['records.v1.unreadable'], raw);
      expect(library.records.single.id, 'record_a');
    });

    test('읽지 못한 다이어리 목록은 따로 남기고 기본 다이어리로 기록을 보여 준다', () async {
      store.values['diaries.v1'] = '깨진 값';
      final library = Library(store);
      await library.migrated;

      expect(store.values['diaries.v1.unreadable'], '깨진 값');
      // 깨진 원본은 사용자가 무언가 바꾸기 전에는 덮어쓰지 않는다.
      expect(store.values['diaries.v1'], '깨진 값');
      expect(library.records, hasLength(2));
    });
  });

  group('다이어리별 기록', () {
    late Library library;

    setUp(() async {
      library = Library(store);
      await library.migrated;
    });

    test('새 다이어리는 빈 상태로 시작하고 이름을 바꿔도 ID 는 그대로다', () async {
      await library.save(record(date: DateTime(2026, 12, 1)));
      final second = (await library.createDiary(name: '여행'))!;

      expect(second.id, isNot(Diary.defaultId));
      expect(library.recordsIn(second.id), isEmpty);
      expect(library.records, hasLength(1));
      expect(Library.labelOf(second), '여행');

      await library.saveSettings(
        diaryLabel: '새 이름',
        journalShowsOriginal: true,
      );
      expect(library.defaultDiaryId, Diary.defaultId);
      expect(Library(store).diaryLabel, '새 이름');
      expect(Library(store).diaryById(second.id)!.name, '여행');
    });

    test('같은 날짜라도 다른 다이어리에는 각각 기록이 있고, 같은 다이어리에서는 하나다', () async {
      final day = DateTime(2026, 12, 3);
      final trip = (await library.createDiary(name: '여행'))!;

      expect(await library.save(record(date: day)), isTrue);
      final other = DailyRecord.fromJson({
        ...record(date: day, title: '여행 이야기').toJson(),
        'id': 'record_trip',
      }).inDiary(trip.id);
      expect(await library.save(other), isTrue);

      expect(library.recordOn(day)!.page.title, '쏟아진 라떼');
      expect(library.recordOn(day, diaryId: trip.id)!.page.title, '여행 이야기');
      expect(library.records, hasLength(1));
      expect(library.recordsIn(trip.id), hasLength(1));

      // 같은 다이어리에 같은 날짜의 다른 기록은 받지 않는다.
      final dup = DailyRecord.fromJson({
        ...other.toJson(),
        'id': 'record_trip_2',
      });
      expect(await library.save(dup), isFalse);

      // 고치면 원래 다이어리에 남는다.
      final edited = library
          .recordById('record_trip')!
          .withPage(other.page.copyWith(title: '고친 여행'), DateTime(2026, 12, 4));
      expect(await library.save(edited), isTrue);
      expect(library.recordOn(day, diaryId: trip.id)!.page.title, '고친 여행');
      expect(library.recordOn(day)!.page.title, '쏟아진 라떼');

      // 지우면 그 다이어리의 그 기록만 사라진다.
      expect(await library.delete('record_trip'), isTrue);
      expect(library.recordOn(day, diaryId: trip.id), isNull);
      expect(library.recordOn(day), isNotNull);

      final reread = Library(store);
      expect(reread.records, hasLength(1));
      expect(reread.recordsIn(trip.id), isEmpty);
    });

    test('없는 다이어리에는 저장하지 않는다', () async {
      final orphan = record(date: DateTime(2026, 12, 5)).inDiary('diary_none');
      expect(await library.save(orphan), isFalse);
      expect(library.records, isEmpty);
    });

    test('챕터 정보는 기본 다이어리에 저장되고 다른 다이어리의 기록은 장식에 세지 않는다', () async {
      await library.setNextPeriod(VolumePeriod.days30);
      await library.startFirstVolume(DateTime(2026, 12, 1));
      final trip = (await library.createDiary(name: '여행'))!;
      await library.save(record(date: DateTime(2026, 12, 2)));
      await library.save(
        DailyRecord.fromJson({
          ...record(date: DateTime(2026, 12, 3)).toJson(),
          'id': 'record_trip',
        }).inDiary(trip.id),
      );

      expect(library.diaryById(Diary.defaultId)!.chapter['current'], isNotNull);
      // 새 다이어리는 챕터가 꺼진 채로 시작한다(2026-12-10 사용자 결정).
      expect(library.diaryById(trip.id)!.chapter, {'enabled': false});
      expect(library.decoratedDates(), {'2026-12-02'});
    });
  });
}
