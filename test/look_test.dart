import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/app/look_scope.dart';
import 'package:night_call/features/books/book_cover.dart';
import 'package:night_call/features/books/diary_settings_screen.dart';
import 'package:night_call/features/call/rising_words.dart';
import 'package:night_call/models/look.dart';
import 'package:night_call/services/library.dart';
import 'package:night_call/services/look_images.dart';

/// 엔진이 직접 만든, 실제로 읽을 수 있는 PNG.
Future<Uint8List> _png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = const Color(0xFF88AACC),
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  late MemoryStore store;
  late MemoryLookImages images;
  late Library library;

  setUp(() {
    store = MemoryStore();
    images = MemoryLookImages();
    library = Library(store, lookImages: images);
  });

  test('고른 적이 없으면 처음 모습이고, 고른 값은 이 브라우저에 남는다', () async {
    expect(library.diaryCover, BookKind.diary);
    expect(library.chatSky, ChatSky.evening);
    expect(library.companion, Companion.girl);

    await library.setLook(sky: ChatSky.night);
    await library.setLook(companion: Companion.rabbit);
    final again = Library(store);
    expect(again.chatSky, ChatSky.night);
    expect(again.companion, Companion.rabbit);
    expect(again.diaryCover, BookKind.diary);
  });

  test('알 수 없는 값이나 깨진 저장값은 처음 모습으로 읽는다', () async {
    await store.write('app.look.v1', '{"cover":"gold","sky":1}');
    expect(Library(store).diaryCover, BookKind.diary);
    expect(Library(store).chatSky, ChatSky.evening);
    await store.write('app.look.v1', 'not json');
    expect(Library(store).companion, Companion.girl);
  });

  test('모든 기록을 지워도 고른 모양은 그대로다', () async {
    await library.setLook(cover: BookKind.heartLock);
    await library.deleteEverything();
    expect(Library(store).diaryCover, BookKind.heartLock);
  });

  testWidgets('대화창의 캐릭터와 하늘이 고른 대로 바로 바뀐다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LookScope(
          library: library,
          child: const FogBackground(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: StandingFigure(),
            ),
          ),
        ),
      ),
    );
    Finder girl() => find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName == StandingFigure.characterAsset,
    );
    expect(girl(), findsOneWidget);

    await library.setLook(companion: Companion.cat, sky: ChatSky.dawn);
    await tester.pump();
    expect(girl(), findsNothing);
    expect(find.byKey(const ValueKey(Companion.cat)), findsOneWidget);

    for (final companion in Companion.values) {
      await library.setLook(companion: companion);
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });

  test('털실 사람은 메인 캐릭터에서 빠지고, 예전에 고른 값은 기본 캐릭터로 읽는다', () async {
    expect(Companion.values.map((c) => c.label), isNot(contains('털실 사람')));
    expect(Companion.values.map((c) => c.key), isNot(contains('person')));
    await store.write(
      'app.look.v1',
      '{"cover":"leather","sky":"evening","companion":"person"}',
    );
    expect(Library(store).companion, Companion.girl);
  });

  testWidgets('올린 사진은 브라우저 사진 저장소에 남고, 기본 이미지로 되돌리면 지워진다', (tester) async {
    final photo = (await tester.runAsync(() => _png(4, 3)))!;
    final ok = await tester.runAsync(
      () => library.setLookImage(LookSlot.cover, photo),
    );
    expect(ok, isTrue);
    expect(library.lookImage(LookSlot.cover)!.aspect, closeTo(4 / 3, 1e-9));
    expect(images.images['cover'], photo);
    // 기록 저장소(localStorage)에는 사진을 넣지 않는다.
    expect(store.values.values.any((v) => v.length > 10000), isFalse);

    // 다시 열어도 남아 있다.
    final again = Library(store, lookImages: images);
    await tester.runAsync(() => again.lookImagesReady);
    expect(again.lookImage(LookSlot.cover)!.bytes, photo);
    expect(again.lookImage(LookSlot.sky), isNull);

    // 모든 기록 삭제로는 지워지지 않는다.
    await again.deleteEverything();
    expect(again.lookImage(LookSlot.cover), isNotNull);

    expect(await again.clearLookImage(LookSlot.cover), isTrue);
    expect(again.lookImage(LookSlot.cover), isNull);
    expect(images.images, isEmpty);
  });

  testWidgets('읽을 수 없거나 너무 큰 사진은 받지 않는다', (tester) async {
    final broken = await tester.runAsync(
      () => library.setLookImage(LookSlot.sky, Uint8List.fromList([1, 2, 3])),
    );
    expect(broken, isFalse);
    final huge = await tester.runAsync(
      () => library.setLookImage(
        LookSlot.sky,
        Uint8List(Library.maxLookImageBytes + 1),
      ),
    );
    expect(huge, isFalse);
    expect(library.lookImage(LookSlot.sky), isNull);
    expect(images.images, isEmpty);
  });

  testWidgets('올린 사진이 대화창 배경, 메인 캐릭터, 다이어리 커버에 바로 보인다', (tester) async {
    final photo = (await tester.runAsync(() => _png(3, 4)))!;
    await tester.pumpWidget(
      MaterialApp(
        home: LookScope(
          library: library,
          child: FogBackground(
            child: ListView(
              children: [
                const StandingFigure(),
                FloatingBook(
                  kind: BookKind.diary,
                  label: '다이어리',
                  records: const [],
                  onOpen: () async {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    Finder memoryImages() =>
        find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage);
    expect(memoryImages(), findsNothing);

    for (final slot in LookSlot.values) {
      await tester.runAsync(() => library.setLookImage(slot, photo));
    }
    await tester.pump();
    expect(memoryImages(), findsNWidgets(3));
    // 기본 커버 사진과 책 든 소녀 그림은 사진으로 바뀌었다.
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == StandingFigure.characterAsset,
      ),
      findsNothing,
    );

    await library.clearLookImage(LookSlot.companion);
    await tester.pump();
    expect(memoryImages(), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('모양과 사진은 한 카드에 있고, 설정 저장은 삭제 카드 바로 위에 있다', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final photo = (await tester.runAsync(() => _png(5, 5)))!;
    final picked = <LookSlot>[];
    lookPhotoPicker = (slot) async {
      picked.add(slot);
      return photo;
    };
    addTearDown(() => lookPhotoPicker = pickLookPhoto);

    await tester.pumpWidget(
      MaterialApp(home: DiarySettingsScreen(library: library)),
    );
    final look = tester.getRect(find.text(DiarySettingsScreen.lookTitle));
    final save = tester.getRect(find.text(DiarySettingsScreen.saveLabel));
    final delete = tester.getRect(find.text(DiarySettingsScreen.deleteTitle));
    expect(find.text('저장과 삭제'), findsNothing);
    expect(find.text('사진으로 바꾸기'), findsNothing);
    expect(look.top, lessThan(save.top));
    expect(save.top, lessThan(delete.top));
    // 한 카드 안: 모양 칩, 미리보기, 사진 단추가 함께 있다.
    for (final slot in LookSlot.values) {
      expect(find.byKey(ValueKey('preview-${slot.key}')), findsOneWidget);
      final preview = tester.getRect(
        find.byKey(ValueKey('preview-${slot.key}')),
      );
      expect(preview.top, greaterThan(look.top));
      expect(preview.top, lessThan(save.top));
    }
    final chip = tester.getRect(find.text(BookKind.values.last.title));
    expect(chip.top, lessThan(save.top));

    final upload = find.byKey(const ValueKey('upload-companion'));
    await tester.ensureVisible(upload);
    await tester.runAsync(() async {
      await tester.tap(upload);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(picked, [LookSlot.companion]);
    expect(library.lookImage(LookSlot.companion), isNotNull);
    expect(find.text('메인 캐릭터를 바꿨어요.'), findsOneWidget);
    // 미리보기는 올린 사진을 보여 준다.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('preview-companion')),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
    expect(find.text('지금: 올린 사진'), findsOneWidget);

    final reset = find.byKey(const ValueKey('reset-companion'));
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pump();
    expect(library.lookImage(LookSlot.companion), isNull);
    // 아직 사진이 없는 자리는 되돌릴 것이 없다.
    expect(
      tester
          .widget<TextButton>(find.byKey(const ValueKey('reset-sky')))
          .onPressed,
      isNull,
    );
  });
}
