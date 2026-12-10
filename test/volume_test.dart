import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/features/books/diary_settings_screen.dart';
import 'package:night_call/features/garden/garden_gate.dart';
import 'package:night_call/features/garden/gate_screen.dart';
import 'package:night_call/models/volume.dart';
import 'package:night_call/services/library.dart';
import 'package:night_call/services/sound_service.dart';

import 'support/fakes.dart';

void main() {
  group('한 권 완성 기준은 달력으로 센다', () {
    test('일 단위는 날짜를 더한다', () {
      expect(
        VolumePeriod.days15.endFrom(DateTime(2026, 12, 20)),
        DateTime(2027, 1, 4),
      );
      expect(
        VolumePeriod.days30.endFrom(DateTime(2026, 2, 1, 23, 50)),
        DateTime(2026, 3, 3),
      );
    });

    test('달·해 단위는 같은 날짜로, 없는 날은 그 달 마지막 날로', () {
      expect(
        VolumePeriod.months2.endFrom(DateTime(2026, 12, 31)),
        DateTime(2027, 2, 28),
      );
      expect(
        VolumePeriod.months6.endFrom(DateTime(2026, 8, 31)),
        DateTime(2027, 2, 28),
      );
      expect(
        VolumePeriod.year1.endFrom(DateTime(2028, 2, 29)),
        DateTime(2029, 2, 28),
      );
      expect(
        VolumePeriod.years2.endFrom(DateTime(2026, 12, 4)),
        DateTime(2028, 12, 4),
      );
    });

    test('기간의 날 수는 달력 날짜 차이다', () {
      final volume = DiaryVolume(
        number: 1,
        start: DateTime(2026, 1, 1),
        period: VolumePeriod.year1,
      );
      expect(volume.days, 365);
      expect(volume.contains(DateTime(2026, 12, 31, 23)), isTrue);
      expect(volume.contains(DateTime(2027, 1, 1)), isFalse);
      expect(volume.isCompleteOn(DateTime(2026, 12, 31, 23, 59)), isFalse);
      expect(volume.isCompleteOn(DateTime(2027, 1, 1)), isTrue);
    });
  });

  group('다이어리 권과 정원 장식', () {
    late MemoryStore store;
    late DateTime today;
    late Library library;

    setUp(() {
      store = MemoryStore();
      today = DateTime(2026, 12, 4, 21);
      library = Library(store, clock: () => today);
    });

    test('시작일을 고르기 전에는 권이 없고, 첫 권은 30일이다', () async {
      expect(library.volume, isNull);
      expect(library.decoratedDates(), isEmpty);

      await library.setNextPeriod(VolumePeriod.months6);
      await library.startFirstVolume(DateTime(2026, 12, 1));

      final volume = Library(store, clock: () => today).volume!;
      expect(volume.number, 1);
      expect(volume.start, DateTime(2026, 12, 1));
      expect(volume.period, VolumePeriod.days30);
      expect(library.nextPeriod, VolumePeriod.months6);
      // 이미 시작한 권은 다시 시작하지 않는다.
      expect(await library.startFirstVolume(DateTime(2026, 11, 1)), isFalse);
    });

    test('기간 안의 날짜만 하루에 한 번 세고, 지우면 그 날짜만 줄어든다', () async {
      await library.startFirstVolume(DateTime(2026, 12, 1));
      await library.save(record(date: DateTime(2026, 11, 30)));
      await library.save(record(date: DateTime(2026, 12, 1)));
      await library.save(record(date: DateTime(2026, 12, 3)));
      // 같은 날짜를 고쳐 저장해도 장식은 늘지 않는다.
      await library.save(
        record(date: DateTime(2026, 12, 3), body: '내용을 덧붙였다.'),
      );
      expect(library.decoratedDates(), {'2026-12-01', '2026-12-03'});

      await library.delete('record_2026-12-01');
      expect(library.decoratedDates(), {'2026-12-03'});
      expect(library.volume!.start, DateTime(2026, 12, 1));
    });

    test('모든 기록 삭제는 장식을 비우고 권의 날짜는 그대로 둔다', () async {
      await library.startFirstVolume(DateTime(2026, 12, 1));
      await library.save(record(date: DateTime(2026, 12, 2)));
      await library.setGateShown(library.decoratedDates());

      await library.deleteEverything();

      expect(library.decoratedDates(), isEmpty);
      expect(library.gateShown, isEmpty);
      expect(library.volume!.start, DateTime(2026, 12, 1));
      expect(library.volume!.end, DateTime(2026, 12, 31));
    });

    test('완성 전에는 넘어갈 수 없고, 완성 뒤에는 보관하고 오늘 새 권을 시작한다', () async {
      await library.startFirstVolume(DateTime(2026, 12, 1));
      await library.setNextPeriod(VolumePeriod.days15);
      await library.save(record(date: DateTime(2026, 12, 2)));
      expect(library.volume!.period, VolumePeriod.days30);
      expect(library.volumeComplete, isFalse);
      expect(await library.startNextVolume(), isFalse);

      today = DateTime(2026, 12, 31, 0, 5);
      expect(library.volumeComplete, isTrue);
      expect(await library.startNextVolume(), isTrue);

      final next = library.volume!;
      expect(next.number, 2);
      expect(next.start, DateTime(2026, 12, 31));
      expect(next.period, VolumePeriod.days15);
      expect(next.end, DateTime(2027, 1, 15));
      expect(library.decoratedDates(), isEmpty);
      final archived = library.finishedVolumes.single;
      expect(archived.number, 1);
      expect(library.decoratedDates(archived), {'2026-12-02'});
    });

    test('설정에서 지금 권의 시작일과 완성 기준을 바꿀 수 있다', () async {
      expect(await library.setVolumeStart(DateTime(2026, 11, 1)), isFalse);
      await library.startFirstVolume(DateTime(2026, 12, 1));
      await library.save(record(date: DateTime(2026, 11, 20)));
      expect(library.decoratedDates(), isEmpty);

      expect(await library.setVolumeStart(DateTime(2026, 11, 15)), isTrue);
      final moved = Library(store, clock: () => today).volume!;
      expect(moved.start, DateTime(2026, 11, 15));
      expect(moved.number, 1);
      expect(moved.end, DateTime(2026, 12, 15));
      expect(library.decoratedDates(), {'2026-11-20'});
      // 오늘 뒤 날짜는 받지 않는다.
      expect(await library.setVolumeStart(DateTime(2026, 12, 5)), isFalse);

      expect(await library.setVolumePeriod(VolumePeriod.months2), isTrue);
      expect(library.volume!.period, VolumePeriod.months2);
      expect(library.volume!.end, DateTime(2027, 1, 15));
      expect(library.nextPeriod, VolumePeriod.first);
    });

    test('바꾸는 시작일은 보관한 앞 권이 끝나기 전일 수 없다', () async {
      await library.startFirstVolume(DateTime(2026, 11, 1));
      today = DateTime(2026, 12, 2, 9);
      await library.startNextVolume();
      expect(library.earliestVolumeStart, DateTime(2026, 12, 1));
      expect(await library.setVolumeStart(DateTime(2026, 11, 30)), isFalse);
      expect(await library.setVolumeStart(DateTime(2026, 12, 1)), isTrue);
      expect(library.volume!.number, 2);
      expect(library.volume!.start, DateTime(2026, 12, 1));
    });
  });

  group('정원문 화면', () {
    late Library library;
    late DateTime today;

    setUp(() {
      today = DateTime(2026, 12, 4, 21);
      library = Library(MemoryStore(), clock: () => today);
    });

    Future<void> showGate(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GateScreen(
              sound: SoundController(FakeSound()),
              library: library,
              onEntered: () {},
              onOpenBooks: () {},
              onOpenSettings: () {},
            ),
          ),
        ),
      );
      await tester.pump();
    }

    GardenGate gate(WidgetTester tester) =>
        tester.widget<GardenGate>(find.byType(GardenGate));

    testWidgets('시작일이 없으면 장식 없는 철문과 시작일 단추를 보여 준다', (tester) async {
      await showGate(tester);

      expect(gate(tester).blooms, isNull);
      await tester.tap(find.text(GateScreen.startDateLabel));
      await tester.pumpAndSettle();
      expect(find.text(GateScreen.startDateHelp), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(library.volume!.start, DateTime(2026, 12, 4));
      expect(find.text(GateScreen.startDateLabel), findsNothing);
      expect(gate(tester).blooms!.grown, isEmpty);
    });

    testWidgets('새로 기록한 날의 장식이 자란다', (tester) async {
      await library.startFirstVolume(DateTime(2026, 12, 1));
      await library.save(record(date: DateTime(2026, 12, 3)));
      await showGate(tester);

      expect(gate(tester).blooms!.grown, {2});
      expect(gate(tester).blooms!.fresh, {2});
      // 자라는 도중에는 덜 자란 크기로 그린다.
      await tester.pump(const Duration(milliseconds: 300));
      expect(gate(tester).blooms!.growth, inExclusiveRange(0, 1));
      await tester.pump(GateScreen.growDuration);
      await tester.pump();
      expect(gate(tester).blooms!.fresh, isEmpty);
      expect(library.gateShown, {'2026-12-03'});

      await library.delete('record_2026-12-03');
      await tester.pump();
      expect(gate(tester).blooms!.grown, isEmpty);
    });

    testWidgets('권이 완성되면 새 다이어리로 넘어가 장식 없는 철문이 된다', (tester) async {
      await library.startFirstVolume(DateTime(2026, 11, 1));
      await library.save(record(date: DateTime(2026, 11, 20)));
      await showGate(tester);
      await tester.pump(GateScreen.growDuration);
      expect(gate(tester).blooms!.grown, {19});

      await tester.tap(find.text(GateScreen.nextVolumeLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(GateScreen.nextVolumeLabel).last);
      await tester.pumpAndSettle();

      expect(library.volume!.number, 2);
      expect(library.volume!.start, DateTime(2026, 12, 4));
      expect(gate(tester).blooms!.grown, isEmpty);
      expect(find.text(GateScreen.nextVolumeLabel), findsNothing);
    });

    testWidgets('설정에서 다음 권 기준과 지금 권 기준을 따로 고른다', (tester) async {
      await library.startFirstVolume(DateTime(2026, 12, 1));
      await tester.pumpWidget(
        MaterialApp(home: DiarySettingsScreen(library: library)),
      );

      expect(find.text(DiarySettingsScreen.periodLabel), findsOneWidget);
      expect(find.text(DiarySettingsScreen.currentPeriodLabel), findsOneWidget);
      final nextYear = find.byKey(const ValueKey('next-1y'));
      await tester.ensureVisible(nextYear);
      await tester.tap(nextYear);
      await tester.pump();

      expect(library.nextPeriod, VolumePeriod.year1);
      expect(library.volume!.period, VolumePeriod.days30);
      expect(tester.widget<ChoiceChip>(nextYear).selected, isTrue);
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const ValueKey('current-30d')))
            .selected,
        isTrue,
      );
      // 시작일·지금 기준·예상 완성일과, 바꾼 기준으로 다음 권이 언제 완성될지 함께 보인다.
      expect(find.text(DiarySettingsScreen.volumeCardTitle), findsOneWidget);
      expect(find.text('다이어리를 채워 문을 꾸며보세요'), findsOneWidget);
      expect(find.text('2026년 12월 1일 (1권)'), findsOneWidget);
      expect(find.text('2026년 12월 31일 (2026년 12월 30일까지 기록)'), findsOneWidget);
      expect(
        find.text('2권을 2026년 12월 31일에 시작하면 2027년 12월 31일에 완성돼요.'),
        findsOneWidget,
      );

      // 지금 권 기준을 바꾸면 완성일이 바로 다시 계산된다.
      final current = find.byKey(const ValueKey('current-15d'));
      await tester.ensureVisible(current);
      await tester.tap(current);
      await tester.pump();
      expect(library.volume!.period, VolumePeriod.days15);
      expect(find.text('2026년 12월 16일 (2026년 12월 15일까지 기록)'), findsOneWidget);
      expect(library.nextPeriod, VolumePeriod.year1);

      // 시작일 바꾸기 단추가 날짜 고르기를 연다.
      await tester.ensureVisible(
        find.text(DiarySettingsScreen.changeStartLabel),
      );
      await tester.tap(find.text(DiarySettingsScreen.changeStartLabel));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(library.volume!.start, DateTime(2026, 12, 1));
    });

    testWidgets('시작일이 없으면 설정 카드에서도 시작일을 고를 수 있다', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: DiarySettingsScreen(library: library)),
      );
      expect(find.text(DiarySettingsScreen.noVolumeNote), findsOneWidget);

      await tester.ensureVisible(find.text(DiarySettingsScreen.pickStartLabel));
      await tester.tap(find.text(DiarySettingsScreen.pickStartLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(library.volume!.start, DateTime(2026, 12, 4));
      expect(library.volume!.period, VolumePeriod.days30);
      expect(find.text('2026년 12월 4일 (1권)'), findsOneWidget);
    });

    testWidgets('오프닝의 안내는 철문 바로 아래의 글이고 눌러도 열리지 않는다', (tester) async {
      var entered = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GateScreen(
              sound: SoundController(FakeSound()),
              library: library,
              onEntered: () => entered++,
              onOpenBooks: () {},
              onOpenSettings: () {},
            ),
          ),
        ),
      );
      expect(GateScreen.inviteLabel, '터치로 열어주세요');
      final invite = find.text(GateScreen.inviteLabel);
      expect(invite, findsOneWidget);
      // 단추나 링크가 아니다.
      expect(
        find.ancestor(
          of: invite,
          matching: find.byWidgetPredicate(
            (w) => w is ButtonStyleButton || w is InkWell,
          ),
        ),
        findsNothing,
      );
      // 철문 바로 아래에 있고, 기존보다 크게 쓴다.
      final gateBottom = tester.getRect(find.byType(GardenGate)).bottom;
      final text = tester.getRect(invite);
      expect(text.top, greaterThan(gateBottom));
      expect(text.top - gateBottom, lessThan(30));
      expect(tester.widget<Text>(invite).style!.fontSize, greaterThan(16));

      await tester.tap(invite, warnIfMissed: false);
      await tester.pump();
      await tester.pump(GateScreen.enterDuration);
      await tester.pump(const Duration(milliseconds: 100));
      expect(entered, 0);
    });
  });
}
