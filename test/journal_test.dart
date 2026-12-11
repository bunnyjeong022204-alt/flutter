import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/features/books/diary_page.dart';
import 'package:night_call/features/books/diary_settings_screen.dart';
import 'package:night_call/features/books/journal_editor_screen.dart';
import 'package:night_call/features/books/journal_sheet.dart';
import 'package:night_call/models/story.dart';
import 'package:night_call/widgets/open_book.dart';
import 'package:night_call/services/library.dart';

import 'support/fakes.dart';

// 1×1 투명 PNG (그리기 시험용, 해독하지 않는다)
final _png = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, //
  0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 13, 73, 68, 65, 84, //
  120, 156, 99, 0, 1, 0, 0, 5, 0, 1, 13, 10, 45, 180, 0, 0, 0, 0, 73, 69, //
  78, 68, 174, 66, 96, 130,
]);

/// 엔진이 직접 만든, 실제로 읽을 수 있는 가로 4 세로 3 PNG.
Future<Uint8List> _realPng() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 4, 3),
    Paint()..color = const Color(0xFF88AACC),
  );
  final image = await recorder.endRecording().toImage(4, 3);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  late MemoryStore store;
  late Library library;
  late DailyRecord day;
  late Uint8List photo;

  setUp(() async {
    store = MemoryStore();
    library = Library(store);
    day = record(date: DateTime(2026, 12, 1));
    await library.save(day);
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> host(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: child));
    await settle(tester);
  }

  group('원문', () {
    test('원문은 대화에서 쓴 글에 덧붙인 글을 잇는다', () {
      final more = day.copyWith(additions: ['저녁에 하나 더.']);
      expect(more.originalText, '카페에 갔어요\n저녁에 하나 더.');
      final back = DailyRecord.fromJson(more.toJson());
      expect(back.additions, ['저녁에 하나 더.']);
      expect(back.originalText, more.originalText);
    });

    test('사진 자리와 손글씨는 저장했다 그대로 읽는다', () {
      const layout = JournalLayout(
        photo: PhotoPlacement(
          x: 0.4,
          y: 0.3,
          width: 0.5,
          aspect: 1.5,
          rotation: 0.1,
        ),
        strokes: [
          InkStroke(
            highlighter: true,
            color: 0x66FFE066,
            size: 0.03,
            points: [(x: 0.1, y: 0.2), (x: 0.3, y: 0.2)],
          ),
        ],
      );
      final back = DailyRecord.fromJson(day.copyWith(journal: layout).toJson())
          .journal;
      expect(back.photo!.x, 0.4);
      expect(back.photo!.height, closeTo(0.5 / 1.5, 1e-9));
      expect(back.photo!.rotation, 0.1);
      expect(back.strokes.single.highlighter, isTrue);
      expect(back.strokes.single.points.last.x, 0.3);
    });
  });

  group('설정', () {
    Future<void> openSettings(WidgetTester tester) async {
      await host(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                Navigator.push(context, DiarySettingsScreen.route(library)),
            child: const Text('열기'),
          ),
        ),
      );
      await tester.tap(find.text('열기'));
      await settle(tester);
    }

    testWidgets('다이어리 이름을 바꾸고, 기본 이름으로 되돌린다', (tester) async {
      expect(library.journalShowsOriginal, isTrue);
      await openSettings(tester);

      await tester.enterText(find.byType(TextField).first, '하루 노트');
      // 다이어리 카드가 위에 생겨 보기 방식 선택은 화면 아래에 있다.
      await tester.ensureVisible(find.text(DiarySettingsScreen.aiLabel));
      await tester.tap(find.text(DiarySettingsScreen.aiLabel));
      await settle(tester);
      // '설정 저장'은 삭제 카드 바로 위, 화면 아래쪽에 있다.
      await tester.ensureVisible(find.text(DiarySettingsScreen.saveLabel));
      await tester.tap(find.text(DiarySettingsScreen.saveLabel));
      await settle(tester);

      expect(library.diaryLabel, '하루 노트');
      expect(library.journalShowsOriginal, isFalse);
      // 다시 열어도 기억한다.
      expect(Library(store).diaryLabel, '하루 노트');

      await openSettings(tester);
      await tester.ensureVisible(find.text(DiarySettingsScreen.restoreLabel));
      await tester.tap(find.text(DiarySettingsScreen.restoreLabel));
      await tester.ensureVisible(find.text(DiarySettingsScreen.originalLabel));
      await tester.tap(find.text(DiarySettingsScreen.originalLabel));
      await settle(tester);
      // '설정 저장'은 삭제 카드 바로 위, 화면 아래쪽에 있다.
      await tester.ensureVisible(find.text(DiarySettingsScreen.saveLabel));
      await tester.tap(find.text(DiarySettingsScreen.saveLabel));
      await settle(tester);
      expect(library.diaryLabel, Library.defaultDiaryLabel);
      expect(library.diaryLabel, '다이어리');
      expect(library.journalShowsOriginal, isTrue);
    });

    testWidgets('설정에는 다이어리 이름 칸 하나만 있다', (tester) async {
      await openSettings(tester);
      expect(find.text(DiarySettingsScreen.nameTitle), findsWidgets);
      expect(find.text('일지 이름'), findsNothing);
      expect(find.text('그림 이름'), findsNothing);
    });

    testWidgets('이름을 비우면 기본 이름이다', (tester) async {
      await library.saveSettings(diaryLabel: '  ', journalShowsOriginal: true);
      expect(library.diaryLabel, Library.defaultDiaryLabel);
    });

    test('예전에 저장한 일지·그림 이름은 지우지 않고 다이어리 이름만 더한다', () async {
      await store.write(
        'diary.settings.v1',
        '{"journal":"하루 노트","picture":"수놓은 날","journalSource":"ai"}',
      );
      final old = Library(store);
      expect(old.diaryLabel, Library.defaultDiaryLabel);
      expect(old.journalShowsOriginal, isFalse);
      await old.saveSettings(diaryLabel: '나의 여름', journalShowsOriginal: false);
      final saved = store.read('diary.settings.v1')!;
      expect(saved, contains('"journal":"하루 노트"'));
      expect(saved, contains('"picture":"수놓은 날"'));
      expect(Library(store).diaryLabel, '나의 여름');
    });
  });

  group('꾸미기', () {
    Future<void> openEditor(WidgetTester tester) async {
      photo = (await tester.runAsync(_realPng))!;
      await host(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<bool>(
                builder: (_) => JournalEditorScreen(
                  library: library,
                  record: library.recordById(day.id)!,
                  pickPhoto: () async => photo,
                ),
              ),
            ),
            child: const Text('열기'),
          ),
        ),
      );
      await tester.tap(find.text('열기'));
      await settle(tester);
    }

    Future<void> addPhoto(WidgetTester tester) async {
      // 사진 크기를 읽는 일은 실제 시간에 돈다.
      await tester.runAsync(() async {
        await tester.tap(find.text(JournalEditorScreen.addPhotoLabel));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await settle(tester);
    }

    Future<void> save(WidgetTester tester) async {
      await tester.runAsync(() async {
        await tester.tap(find.text(JournalEditorScreen.saveLabel));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await settle(tester);
    }

    Rect pageBox(WidgetTester tester) => tester.getRect(find.byType(DiaryPage));

    testWidgets('사진은 한 장만 붙고, 빼면 다시 붙일 수 있다', (tester) async {
      await openEditor(tester);
      await addPhoto(tester);
      expect(find.bySemanticsLabel('이 날짜의 사진'), findsOneWidget);
      expect(find.text(JournalEditorScreen.addPhotoLabel), findsNothing);

      await tester.tap(find.text(JournalEditorScreen.removePhotoLabel));
      await settle(tester);
      expect(find.bySemanticsLabel('이 날짜의 사진'), findsNothing);

      await addPhoto(tester);
      expect(find.bySemanticsLabel('이 날짜의 사진'), findsOneWidget);
      await save(tester);

      expect(library.photoFor(day.id), photo);
      expect(library.recordById(day.id)!.pageDecor!.photo, isNotNull);
      // 다른 기기 저장 공간에서 다시 읽어도 남아 있다.
      expect(Library(store).photoFor(day.id), photo);
    });

    testWidgets('읽을 수 없는 사진은 붙이지 않고 알려 준다', (tester) async {
      await host(
        tester,
        JournalEditorScreen(
          library: library,
          record: day,
          pickPhoto: () async => Uint8List.fromList([1, 2, 3]),
        ),
      );
      await addPhoto(tester);
      expect(find.textContaining('사진을 열지 못했어요'), findsOneWidget);
      expect(find.bySemanticsLabel('이 날짜의 사진'), findsNothing);
    });

    testWidgets('글과 그림을 나누는 단추 없이 한 쪽 전체를 한꺼번에 꾸민다', (tester) async {
      await openEditor(tester);
      expect(find.text('꾸미기'), findsOneWidget);
      expect(find.text('글 쪽'), findsNothing);
      expect(find.byType(SegmentedButton<Object>), findsNothing);
      // 꾸미는 화면에도 날짜, 그림, 글이 한 쪽에 있다.
      expect(find.byType(DiaryPage), findsOneWidget);
      expect(find.byType(PictureSpread), findsOneWidget);
      expect(find.byType(JournalSheet), findsOneWidget);

      final page = pageBox(tester);
      final picture = tester.getRect(find.byType(PictureSpread));
      final sheet = tester.getRect(find.byType(JournalSheet));
      await tester.tap(find.bySemanticsLabel('글씨'));
      await settle(tester);
      // 그림 위에서 글 쪽까지 한 획으로 긋는다.
      await tester.dragFrom(
        Offset(page.left + 60, picture.center.dy),
        Offset(40, sheet.top + 40 - picture.center.dy),
      );
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('형광펜'));
      await settle(tester);
      await tester.dragFrom(
        Offset(page.left + 60, sheet.top + 30),
        const Offset(150, 0),
      );
      await settle(tester);
      await save(tester);

      final saved = Library(store).recordById(day.id)!;
      final strokes = saved.pageDecor!.strokes;
      expect(strokes.map((s) => s.highlighter), [false, true]);
      final w = page.width;
      expect(
        strokes.first.points.first.y * w,
        closeTo(picture.center.dy - page.top, 2),
      );
      expect(
        strokes.first.points.last.y * w,
        greaterThan(sheet.top - page.top),
      );
      // 예전처럼 나눠 두는 꾸밈은 비고, 그림은 그대로다.
      expect(saved.journal.isEmpty, isTrue);
      expect(saved.pictureDecor.isEmpty, isTrue);
      expect(saved.page.scene.toJson(), day.page.scene.toJson());
      expect(saved.page.seed, day.page.seed);
    });

    testWidgets('되돌리기와 지우개', (tester) async {
      await openEditor(tester);
      final page = pageBox(tester);
      final y1 = page.top + 120, y2 = page.top + 220;
      await tester.tap(find.bySemanticsLabel('글씨'));
      await settle(tester);
      await tester.dragFrom(Offset(page.left + 60, y1), const Offset(120, 0));
      await tester.dragFrom(Offset(page.left + 60, y2), const Offset(120, 0));
      await tester.dragFrom(
        Offset(page.left + 60, page.top + 170),
        const Offset(120, 0),
      );
      await settle(tester);
      await tester.tap(find.byTooltip(JournalEditorScreen.undoLabel));
      await settle(tester);

      await tester.tap(find.bySemanticsLabel('지우개'));
      await settle(tester);
      await tester.dragFrom(
        Offset(page.left + 100, y1 - 20),
        const Offset(0, 40),
      );
      await settle(tester);
      await save(tester);

      final strokes = library.recordById(day.id)!.pageDecor!.strokes;
      expect(strokes, hasLength(1));
      expect(
        strokes.single.points.first.y * page.width,
        closeTo(y2 - page.top, 2),
      );
    });

    testWidgets('사진 스티커는 쪽 어디로든 옮기고, 그림 장수에 들지 않는다', (tester) async {
      await openEditor(tester);
      await addPhoto(tester);
      final page = pageBox(tester);
      final sticker = tester.getRect(find.bySemanticsLabel('사진 옮기기'));
      final picture = tester.getRect(find.byType(PictureSpread));
      // 글 쪽에 처음 놓인 사진을 그림 위로 끌어 올린다.
      expect(sticker.top, greaterThan(picture.bottom));
      await tester.dragFrom(
        sticker.center,
        Offset(0, picture.top + 40 - sticker.top),
      );
      await settle(tester);
      await save(tester);

      final saved = Library(store).recordById(day.id)!;
      final placed = saved.pageDecor!.photo!;
      expect(placed.y * page.width, lessThan(picture.bottom - page.top));
      expect(Library(store).photoFor(day.id), photo);
      expect(saved.page.seed, day.page.seed);
      expect(saved.page.scene.toJson(), day.page.scene.toJson());
    });

    testWidgets('예전에 글 쪽·그림에 따로 둔 꾸밈은 같은 자리로 옮겨 와 한 번에 저장된다', (tester) async {
      const pageInk = InkStroke(
        highlighter: false,
        color: 0xFF2B2622,
        size: 0.01,
        points: [(x: 0.2, y: 0.3), (x: 0.4, y: 0.3)],
      );
      const pictureInk = InkStroke(
        highlighter: true,
        color: 0xFFFFE45C,
        size: 0.034,
        points: [(x: 0.1, y: 0.1), (x: 0.5, y: 0.1)],
      );
      final real = (await tester.runAsync(_realPng))!;
      await library.setPhoto(day.id, real);
      await library.save(
        day.copyWith(
          journal: const JournalLayout(
            photo: PhotoPlacement(x: 0.5, y: 0.2, width: 0.4, aspect: 1),
            strokes: [pageInk],
          ),
          pictureDecor: const JournalLayout(strokes: [pictureInk]),
        ),
      );
      await openEditor(tester);
      final w = pageBox(tester).width;
      final g = PageGeometry(w);
      await save(tester);

      final saved = library.recordById(day.id)!;
      expect(saved.journal.isEmpty, isTrue);
      expect(saved.pictureDecor.isEmpty, isTrue);
      final decor = saved.pageDecor!;
      expect(decor.strokes, hasLength(2));
      final text = decor.strokes.firstWhere((s) => !s.highlighter);
      expect(text.points.first.x, 0.2);
      expect(
        text.points.first.y,
        closeTo(g.textTop + PageGeometry.sheetTop + 0.3 - 0.17, 1e-9),
      );
      final onPicture = decor.strokes.firstWhere((s) => s.highlighter);
      expect(onPicture.points.first.x, closeTo(0.03 + 0.1 * 0.94, 1e-9));
      expect(
        onPicture.points.first.y,
        closeTo(g.pictureTop + 0.1 * 0.94, 1e-9),
      );
      expect(onPicture.size, closeTo(0.034 * 0.94, 1e-9));
      expect(decor.photo!.x, 0.5);
      expect(decor.photo!.width, 0.4);
      expect(library.photoFor(day.id), real);
    });

    testWidgets('바꾼 것을 버리면 저장된 다이어리는 그대로다', (tester) async {
      await openEditor(tester);
      await addPhoto(tester);
      await tester.tap(find.byTooltip('취소'));
      await settle(tester);
      await tester.tap(find.text('버리기'));
      await settle(tester);

      expect(library.photoFor(day.id), isNull);
      expect(library.recordById(day.id)!.pageDecor, isNull);
    });
  });

  test('쪽 꾸밈이 있으면 그대로 쓰고, 예전 꾸밈이 없으면 비어 있다', () {
    const g = PageGeometry(400);
    expect(g.decorFor(day).isEmpty, isTrue);
    const decor = JournalLayout(
      strokes: [
        InkStroke(
          highlighter: false,
          color: 0xFF2B2622,
          size: 0.01,
          points: [(x: 0.5, y: 0.9)],
        ),
      ],
    );
    final withDecor = day.copyWith(pageDecor: decor);
    expect(identical(g.decorFor(withDecor), decor), isTrue);
    final back = DailyRecord.fromJson(withDecor.toJson());
    expect(back.pageDecor!.strokes.single.points.single.y, 0.9);
  });

  testWidgets('글은 사진 자리를 피해 흐른다', (tester) async {
    const width = 360.0;
    const photo = PhotoPlacement(x: 0.45, y: 0.22, width: 0.45, aspect: 1);
    final text = List.filled(30, '오늘은 비가 와서 우산을 쓰고 걸었다.').join(' ');
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: SingleChildScrollView(
            child: SizedBox(
              width: width,
              child: JournalSheet(
                date: '2026년 12월 1일',
                text: text,
                layout: const JournalLayout(photo: photo),
                photo: _png,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final photoRect = Rect.fromLTWH(
      photo.x * width,
      photo.y * width,
      photo.width * width,
      photo.height * width,
    );
    final runs = tester
        .widgetList<Text>(find.byType(Text))
        .where((t) => t.softWrap == false)
        .toList();
    expect(runs.length, greaterThan(10));
    var beside = 0;
    for (final run in runs) {
      final rect = tester.getRect(find.byWidget(run));
      expect(rect.overlaps(photoRect.deflate(2)), isFalse, reason: run.data);
      if (rect.top < photoRect.bottom && rect.bottom > photoRect.top) beside++;
    }
    // 사진 옆에도 글이 놓인다(사진 줄을 통째로 비우지 않는다).
    expect(beside, greaterThan(0));
    // 사진이 있어도 글은 모두 실린다.
    final shown = runs.map((t) => t.data!).join().replaceAll(' ', '');
    expect(shown, text.replaceAll(' ', ''));
  });
}
