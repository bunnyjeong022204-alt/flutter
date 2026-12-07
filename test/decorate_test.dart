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
  PhotoMood? mood;

  setUp(() {
    mood = null;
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
                    return DecorPhoto(
                      name: 'p$picks.png',
                      bytes: _png,
                      mood: mood,
                    );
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
    await tap(tester, '파스텔');
    await settle(tester);

    await tap(tester, DecorPanel.drawLabel);
    final choices = asked.single;
    expect(choices.dreamy, isFalse);
    expect(choices.event, '');
    expect(choices.place, 'school');
    expect(choices.mood, 'warm');
    expect(choices.palette, 'pastel');
    expect(choices.extras, isEmpty);
    expect(choices.wish, '침대에 누워 있다');
    expect(choices.toJson().containsKey('photo'), isFalse);
  });

  testWidgets('그리지 못한 자유 요청은 미리보기 아래에 알린다', (tester) async {
    await open(tester);
    await tap(tester, DecorPanel.drawLabel);
    pending.single.complete(
      const GeneratedScene(
        SceneSpec(
          description: '',
          background: 'park',
          weather: 'rain',
          objects: ['person'],
          unmet: ['물구나무 자세는 그릴 수 없어 서 있는 모습으로 그렸어요'],
        ),
        isMock: false,
      ),
    );
    await settle(tester);
    expect(
      find.text('자유 요청 안내: 물구나무 자세는 그릴 수 없어 서 있는 모습으로 그렸어요'),
      findsOneWidget,
    );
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
    expect(root['children'], [
      'wish',
      'place',
      'mood',
      'palette',
      'photo',
      'preview',
      'actions',
    ]);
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

  testWidgets('고른 참고 사진의 색감과 밝기가 새 그림에 들어간다', (tester) async {
    mood = const PhotoMood(tint: 0xFF2040A0, weather: 'night');
    await open(tester);
    expect(find.text(DecorPanel.photoHint), findsOneWidget);
    await tap(tester, '사진 고르기');
    await tap(tester, DecorPanel.drawLabel);
    // 사진은 그리기 요청에 들어가지 않는다.
    expect(asked.single.toJson().containsKey('photo'), isFalse);
    pending.single.complete(const GeneratedScene(cafeScene, isMock: true));
    await settle(tester);
    await tap(tester, DecorPanel.applyLabel);

    final scene = result!.scene;
    expect(scene.tint, 0xFF2040A0);
    // 일기에 날씨가 없을 때만 사진의 밝기로 하늘을 고른다. 장소와 사람은 그대로다.
    expect(scene.weather, 'night');
    expect(scene.background, cafeScene.background);
    expect(scene.objects, cafeScene.objects);
    expect(SceneSpec.fromJson(scene.toJson()).tint, 0xFF2040A0);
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

  test('대화 중 고른 그림 테마는 초안과 함께 보관되고 그대로 다시 열린다', () {
    const theme = DecorChoices(
      event: '우산을 같이 쓴 순간',
      place: 'forest',
      mood: 'calm',
      palette: 'muted',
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
