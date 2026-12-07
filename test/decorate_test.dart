import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/features/decorate/decor_catalog.dart';
import 'package:night_call/features/decorate/decor_choices.dart';
import 'package:night_call/features/decorate/decor_panel.dart';
import 'package:night_call/features/decorate/decorate_sheet.dart';
import 'package:night_call/features/decorate/photo_mood.dart';
import 'package:night_call/models/story.dart';
import 'package:night_call/services/ai_service.dart';

import 'support/fakes.dart';

void main() {
  late List<DecorChoices> asked;
  late List<Completer<GeneratedScene>> pending;
  DecorResult? result;
  late bool closed;

  setUp(() {
    asked = [];
    pending = [];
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

  testWidgets('참고 사진·미리보기 없이, 그리면 바로 새 그림으로 닫힌다', (tester) async {
    await open(tester);
    expect(find.text(DecorPanel.title), findsOneWidget);
    expect(find.text('사진 고르기'), findsNothing);
    expect(find.text('미리보기'), findsNothing);

    await tap(tester, DecorPanel.drawLabel);
    expect(asked.single.place, 'city');
    expect(asked.single.event, '');
    expect(asked.single.mood, isNull);
    expect(asked.single.dreamy, isFalse);
    expect(enabled(tester, DecorPanel.drawLabel), isFalse);
    expect(find.text(DecorateSheet.drawingText), findsOneWidget);
    expect(closed, isFalse);

    pending.single.complete(const GeneratedScene(rainScene, isMock: false));
    await settle(tester);
    expect(closed, isTrue);
    expect(result!.scene.weather, 'rain');
    expect(result!.seed, 4);
  });

  testWidgets('다시 만들기도 그림 테마와 같은 칸(자유 요청·배경·분위기·색감)만 두고, 고른 값을 그대로 보낸다', (
    tester,
  ) async {
    await open(tester);
    // 그림 테마에 없는 칸은 없다.
    expect(find.text('그릴 순간'), findsNothing);
    expect(find.text('곁들일 요소'), findsNothing);
    expect(find.text('몽환적'), findsNothing);
    expect(find.text(DecorPanel.redrawWishHint), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '침대에 누워 있다');
    await tap(tester, '강의실');
    await tap(tester, '따뜻');
    // 색감은 글자 대신 색 조합 칩이다.
    expect(find.text('파스텔'), findsNothing);
    expect(
      find.byType(PaletteChip),
      findsNWidgets(DecorChoices.palettes.length),
    );
    await tester.ensureVisible(find.byType(PaletteChip).at(3));
    await settle(tester);
    await tester.tap(find.byType(PaletteChip).at(3));
    await settle(tester);
    expect(
      tester.widget<PaletteChip>(find.byType(PaletteChip).at(3)).selected,
      isTrue,
    );

    await tap(tester, DecorPanel.drawLabel);
    final choices = asked.single;
    expect(choices.dreamy, isFalse);
    expect(choices.event, '');
    expect(choices.place, 'school');
    expect(choices.mood, 'warm');
    expect(choices.palette, 'sage');
    expect(choices.extras, isEmpty);
    expect(choices.wish, '침대에 누워 있다');
    expect(choices.toJson().containsKey('photo'), isFalse);
  });

  testWidgets('칸마다 "기본" 단추로 그 칸만 기본값으로 되돌린다', (tester) async {
    await open(tester);
    Future<void> reset(String label) async {
      final finder = find.byKey(ValueKey('reset-$label'));
      await tester.ensureVisible(finder);
      await settle(tester);
      await tester.tap(finder);
      await settle(tester);
    }

    bool resettable(String label) =>
        tester
            .widget<ButtonStyleButton>(find.byKey(ValueKey('reset-$label')))
            .onPressed !=
        null;

    // 처음에는 모두 기본값이라 누를 수 없다.
    for (final label in ['자유 요청', '배경', '분위기', '색감']) {
      expect(resettable(label), isFalse, reason: label);
    }
    await tester.enterText(find.byType(TextField).first, '고래');
    await tap(tester, '강의실');
    await tap(tester, '따뜻');
    await tester.ensureVisible(find.byType(PaletteChip).first);
    await settle(tester);
    await tester.tap(find.byType(PaletteChip).first);
    await settle(tester);
    for (final label in ['자유 요청', '배경', '분위기', '색감']) {
      expect(resettable(label), isTrue, reason: label);
    }
    // 배경만 되돌리면 다른 칸은 그대로다.
    await reset('배경');
    expect(resettable('배경'), isFalse);
    expect(resettable('분위기'), isTrue);
    await reset('자유 요청');
    await reset('분위기');
    await reset('색감');

    await tap(tester, DecorPanel.drawLabel);
    final choices = asked.single;
    expect(choices.wish, '');
    expect(choices.place, DecorChoices.defaultPlace);
    expect(choices.mood, isNull);
    expect(choices.palette, isNull);
  });

  test('다시 만들기 패널은 그림 테마와 같은 칸에서, 대화 중에 고른 테마로 시작한다', () {
    final messages = DecorPanel.messages(
      initial: const DecorChoices(place: 'cafe', mood: 'chic', wish: '검은 머리'),
    );
    final components = [
      for (final m in messages)
        if (m['updateComponents'] case {'components': final List c})
          for (final x in c) x as Map,
    ];
    final root = components.firstWhere((c) => c['id'] == 'root');
    expect(root['children'], ['wish', 'place', 'mood', 'palette', 'actions']);
    final place = components.firstWhere((c) => c['id'] == 'place');
    expect(
      [for (final o in place['options'] as List) (o as Map)['value']],
      [for (final p in DecorChoices.themePlaces) p.value],
    );
    final data =
        messages
                .map((m) => m['updateDataModel'])
                .whereType<Map>()
                .single['value']
            as Map;
    expect(data['place'], ['cafe']);
    expect(data['mood'], ['chic']);
    expect(data['wish'], '검은 머리');
  });

  test('사진 화소에서 대표 색과 밝기를 읽고, 일기의 날씨는 바꾸지 않는다', () {
    Uint8List pixels(int r, int g, int b) => Uint8List.fromList([
      for (var i = 0; i < 16; i++) ...[r, g, b, 255],
    ]);
    final dark = PhotoMood.fromPixels(pixels(20, 20, 40))!;
    expect(dark.weather, 'night');
    final grey = PhotoMood.fromPixels(pixels(150, 150, 150))!;
    expect(grey.weather, 'cloud');
    final warm = PhotoMood.fromPixels(pixels(240, 160, 80))!;
    expect(warm.weather, isNull);
    expect(warm.tint, 0xFFF0A050);
    expect(dark.applyTo(rainScene).weather, rainScene.weather);
    expect(PhotoMood.fromPixels(Uint8List(0)), isNull);
  });

  testWidgets('그리기에 실패하면 알려주고 적용할 수 없다', (tester) async {
    await open(tester);
    await tap(tester, DecorPanel.drawLabel);
    pending.single.completeError(const AiException('그림을 만들지 못했어요.'));
    await settle(tester);

    expect(find.textContaining('그림을 만들지 못했어요. 지금 그림은 그대로예요.'), findsOneWidget);
    expect(closed, isFalse);
    expect(enabled(tester, DecorPanel.drawLabel), isTrue);

    await tap(tester, DecorPanel.cancelLabel);
    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('그리기 전에 취소하면 아무것도 바꾸지 않는다', (tester) async {
    await open(tester);
    await tap(tester, DecorPanel.cancelLabel);
    expect(closed, isTrue);
    expect(result, isNull);
    expect(asked, isEmpty);
  });

  test('색 조합은 Figma 프레임의 색 그대로이고, 고르면 장면에 실려 그림 전체에 은은하게 입혀진다', () {
    expect(DecorChoices.paletteColors.keys, [
      for (final p in DecorChoices.palettes) p.value,
    ]);
    expect(DecorChoices.paletteColors['dusk'], [
      0xFF58355E,
      0xFFE03616,
      0xFFFFF689,
      0xFFCFFFB0,
      0xFF5998C5,
    ]);
    expect(DecorChoices.paletteOptions().first['colors'], [
      '#58355E',
      '#E03616',
      '#FFF689',
      '#CFFFB0',
      '#5998C5',
    ]);
    final scene = SceneSpec.fromJson({
      ...rainScene.toJson(),
      'palette': 'sage',
    });
    expect(scene.palette, 'sage');
    expect(SceneSpec.fromJson(scene.toJson()).palette, 'sage');
    expect(scene.wash, isNotNull);
    // 참고 사진의 색이 있으면 그 색이 먼저다.
    expect(scene.copyWith(tint: 0xFF102030).wash, 0xFF102030);
    expect(
      SceneSpec.fromJson({...rainScene.toJson(), 'palette': 'pastel'}).palette,
      isNull,
    );
    expect(rainScene.wash, isNull);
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

  test('대화 중 고른 그림 테마는 초안과 함께 보관되고 그대로 다시 열린다', () {
    const theme = DecorChoices(
      event: '우산을 같이 쓴 순간',
      place: 'forest',
      mood: 'calm',
      palette: 'espresso',
      extras: ['star'],
      wish: '따뜻하게',
      dreamy: true,
    );
    final again = DecorChoices.fromData(theme.toData());
    expect(again.toJson(), theme.toJson());

    final draft = CallDraft(
      sessionId: 's',
      startedAt: DateTime(2026, 12, 4, 21),
      messages: const [],
      diaryDate: DateTime(2026, 12, 1),
      theme: theme,
    );
    final read = CallDraft.fromJson(draft.toJson());
    expect(read.theme!.toJson(), theme.toJson());
    expect(read.targetDate, DateTime(2026, 12, 1));
    expect(read.withDiaryDate(DateTime(2026, 12, 2)).theme, isNotNull);
    expect(read.appendConfirmedFor(DateTime(2026, 12, 1)), isFalse);
    final confirmed = CallDraft.fromJson({
      ...draft.toJson(),
      'appendConfirmedOn': '2026-12-01',
    });
    expect(confirmed.appendConfirmedFor(DateTime(2026, 12, 1, 9)), isTrue);
    expect(confirmed.appendConfirmedFor(DateTime(2026, 12, 2)), isFalse);
    expect(
      confirmed.withDiaryDate(DateTime(2026, 12, 2)).appendConfirmedOn,
      isNotNull,
    );
    // 예전 초안에는 테마가 없다.
    final old = Map<String, dynamic>.from(draft.toJson())..remove('theme');
    expect(CallDraft.fromJson(old).theme, isNull);

    // 테마 패널은 같은 고르기 칸을 쓰고, 그리기·사진 칸은 없다.
    final ids = [
      for (final m in DecorPanel.messages(theme: true))
        if (m['updateComponents'] case {'components': final List c})
          for (final x in c) (x as Map)['id'],
    ];
    expect(ids, containsAll(['wish', 'place', 'mood', 'save', 'cancel']));
    expect(ids, isNot(contains('draw')));
    expect(ids, isNot(contains('photo')));
  });

  test('그림 테마: 자유 요청이 맨 위, 그릴 순간·곁들일 요소·표현은 없고 배경·분위기는 정해진 것만', () {
    final messages = DecorPanel.messages(
      theme: true,
      initial: const DecorChoices(
        event: '우산',
        place: 'flowers',
        mood: 'cozy',
        extras: ['star'],
        wish: '따뜻하게',
        dreamy: true,
      ),
    );
    final components = [
      for (final m in messages)
        if (m['updateComponents'] case {'components': final List c})
          for (final x in c) x as Map,
    ];
    final byId = {for (final c in components) c['id']: c};
    expect(byId['root']!['children'], [
      'wish',
      'place',
      'mood',
      'palette',
      'actions',
    ]);
    expect(byId.keys, isNot(contains('event')));
    expect(byId.keys, isNot(contains('extras')));
    expect(byId.keys, isNot(contains('look')));
    expect(byId['wish']!['emphasis'], isTrue);
    List<Object?> labels(String id) => [
      for (final o in byId[id]!['options'] as List) (o as Map)['label'],
    ];
    // 배경은 그림 코드에 실제로 있는 배경 전부(꽃밭·비 오는 정원 제외).
    expect(labels('place'), [
      '도시 일상',
      '거리',
      '카페',
      '식당',
      '강의실',
      '회사',
      '연습실',
      '내 방',
      '공원',
      '숲속',
      '바다',
      '버스 안',
      '지하철 안',
      '밤하늘',
    ]);
    expect(labels('place'), isNot(contains('꽃밭')));
    expect(labels('place'), isNot(contains('비 오는 정원')));
    expect(labels('mood'), ['차분', '따뜻', '미니멀', '시크', '로맨틱']);

    // 예전에 보관한 테마의 보이지 않는 값은 비우고 자유 요청은 남긴다.
    final data = [
      for (final m in messages)
        if (m['updateDataModel'] case {'value': final Map v}) v,
    ].single;
    final shown = DecorChoices.fromData(data.cast<String, Object?>());
    expect(shown.wish, '따뜻하게');
    expect(shown.event, isEmpty);
    expect(shown.extras, isEmpty);
    expect(shown.dreamy, isFalse);
    expect(shown.place, DecorChoices.defaultPlace);
    expect(shown.mood, isNull);

    // 새 분위기 값은 저장했다 그대로 읽는다.
    final romantic = DecorChoices.fromData({
      'mood': ['romantic'],
    });
    expect(DecorChoices.fromJson(romantic.toJson()).mood, 'romantic');
  });
}
