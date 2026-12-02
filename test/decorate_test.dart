import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/features/decorate/decor_catalog.dart';
import 'package:night_call/features/decorate/decor_choices.dart';
import 'package:night_call/features/decorate/decor_panel.dart';
import 'package:night_call/features/decorate/decorate_sheet.dart';
import 'package:night_call/models/story.dart';
import 'package:night_call/services/ai_service.dart';

import 'support/fakes.dart';

// 1×1 투명 PNG
final _png = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, //
  0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 13, 73, 68, 65, 84, //
  120, 156, 99, 0, 1, 0, 0, 5, 0, 1, 13, 10, 45, 180, 0, 0, 0, 0, 73, 69, //
  78, 68, 174, 66, 96, 130,
]);

void main() {
  late List<DecorChoices> asked;
  late List<Completer<GeneratedScene>> pending;
  late int picks;
  DecorResult? result;
  late bool closed;

  setUp(() {
    asked = [];
    pending = [];
    picks = 0;
    result = null;
    closed = false;
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showDecorateSheet(
                  context,
                  style: PictureStyle.cross,
                  seed: 3,
                  pickPhoto: () async {
                    picks++;
                    return DecorPhoto(name: 'p$picks.png', bytes: _png);
                  },
                  draw: (choices) {
                    asked.add(choices);
                    final c = Completer<GeneratedScene>();
                    pending.add(c);
                    return c.future;
                  },
                );
                closed = true;
              },
              child: const Text('다시 그리기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('다시 그리기'));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await settle(tester);
    await tester.tap(find.text(text));
    await settle(tester);
  }

  bool enabled(WidgetTester tester, String label) {
    final button = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    return button.onPressed != null;
  }

  test('패널은 등록한 꾸미기 컴포넌트만 그릴 수 있다', () {
    expect(DecorCatalog.build().components.keys.toSet(), {
      'DecorPanel',
      'DecorRow',
      'DecorChoice',
      'DecorText',
      'DecorPhoto',
      'DecorPreview',
      'DecorButton',
    });
    expect(DecorCatalog.build().functions, isEmpty);
  });

  testWidgets('사진 없이 기본 제안으로 그리고, 미리 본 뒤 적용한다', (tester) async {
    await open(tester);
    expect(find.text(DecorPanel.title), findsOneWidget);
    expect(enabled(tester, DecorPanel.applyLabel), isFalse);

    await tap(tester, DecorPanel.drawLabel);
    expect(asked.single.place, 'city');
    expect(asked.single.event, '');
    expect(asked.single.mood, isNull);
    // 고르지 않으면 현실적인 장면이다.
    expect(asked.single.dreamy, isFalse);
    expect(asked.single.toJson()['dreamy'], isFalse);
    expect(enabled(tester, DecorPanel.drawLabel), isFalse);

    pending.single.complete(const GeneratedScene(rainScene, isMock: false));
    await settle(tester);
    expect(find.bySemanticsLabel('새 자수 그림 미리보기'), findsOneWidget);
    expect(closed, isFalse);

    await tap(tester, DecorPanel.applyLabel);
    expect(closed, isTrue);
    expect(result!.scene.weather, 'rain');
    expect(result!.seed, 4);
  });

  testWidgets('고른 분위기·배경·색감·요소·요청을 그대로 보낸다', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField).first, '우산을 같이 쓴 순간');
    await tap(tester, '밤하늘');
    await tap(tester, '포근한');
    await tap(tester, '파스텔');
    await tap(tester, '나비');
    await tap(tester, '작은 집');
    await tap(tester, '나비'); // 다시 누르면 빠진다.
    await tester.enterText(find.byType(TextField).at(1), '따뜻하게');
    await tap(tester, '몽환적');
    await settle(tester);

    await tap(tester, DecorPanel.drawLabel);
    final choices = asked.single;
    expect(choices.dreamy, isTrue);
    expect(choices.event, '우산을 같이 쓴 순간');
    expect(choices.place, 'night_sky');
    expect(choices.mood, 'cozy');
    expect(choices.palette, 'pastel');
    expect(choices.extras, ['house']);
    expect(choices.wish, '따뜻하게');
    expect(choices.toJson().containsKey('photo'), isFalse);
  });

  testWidgets('사진은 한 장만 받고, 빼면 다시 고를 수 있다', (tester) async {
    await open(tester);
    await tap(tester, '사진 고르기');
    expect(picks, 1);
    expect(find.bySemanticsLabel('고른 사진 p1.png'), findsOneWidget);

    await tap(tester, '사진 고르기');
    expect(picks, 1);
    expect(find.text(DecorateSheet.onePhotoNotice), findsOneWidget);
    expect(find.bySemanticsLabel('고른 사진 p1.png'), findsOneWidget);

    await tap(tester, '사진 빼기');
    expect(find.text(DecorateSheet.onePhotoNotice), findsNothing);
    await tap(tester, '사진 고르기');
    expect(picks, 2);
    expect(find.bySemanticsLabel('고른 사진 p2.png'), findsOneWidget);
  });

  testWidgets('그리기에 실패하면 알려주고 적용할 수 없다', (tester) async {
    await open(tester);
    await tap(tester, DecorPanel.drawLabel);
    pending.single.completeError(const AiException('그림을 만들지 못했어요.'));
    await settle(tester);

    expect(find.textContaining('그림을 만들지 못했어요. 지금 그림은 그대로예요.'), findsOneWidget);
    expect(enabled(tester, DecorPanel.applyLabel), isFalse);
    expect(enabled(tester, DecorPanel.drawLabel), isTrue);

    await tap(tester, DecorPanel.cancelLabel);
    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('새 그림을 보고도 취소하면 아무것도 바꾸지 않는다', (tester) async {
    await open(tester);
    await tap(tester, DecorPanel.drawLabel);
    pending.single.complete(const GeneratedScene(rainScene, isMock: false));
    await settle(tester);

    await tap(tester, DecorPanel.cancelLabel);
    expect(closed, isTrue);
    expect(result, isNull);
  });

  test('목록에 없는 값은 버린다', () {
    final choices = DecorChoices.fromData({
      'place': ['moon'],
      'mood': ['cozy'],
      'extras': ['star', 'cat'],
      'wish': '  여러   칸  ',
    });
    expect(choices.place, DecorChoices.defaultPlace);
    expect(choices.mood, 'cozy');
    expect(choices.extras, ['star']);
    expect(choices.wish, '여러 칸');
  });
}
