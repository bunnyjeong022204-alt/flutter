import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/app/look_scope.dart';
import 'package:night_call/features/call/rising_words.dart';
import 'package:night_call/models/look.dart';
import 'package:night_call/services/library.dart';


void main() {
  late MemoryStore store;
  late Library library;

  setUp(() {
    store = MemoryStore();
    library = Library(store);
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
}
