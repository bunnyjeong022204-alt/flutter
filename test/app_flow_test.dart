import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/features/decorate/decor_choices.dart';
import 'package:night_call/features/decorate/decor_panel.dart';
import 'package:night_call/app/app.dart';
import 'package:night_call/app/theme/typography.dart';
import 'package:night_call/features/books/diary_settings_screen.dart';
import 'package:night_call/features/books/look_editor.dart'
    show LookEditor, LookSheet;
import 'package:night_call/features/books/my_books_screen.dart';
import 'package:night_call/features/call/call_controller.dart';
import 'package:night_call/features/call/call_header.dart';
import 'package:night_call/features/call/call_screen.dart';
import 'package:night_call/features/call/composer.dart';
import 'package:night_call/features/call/rising_words.dart';
import 'package:night_call/features/garden/garden_gate.dart';
import 'package:night_call/features/garden/gate_screen.dart';
import 'package:night_call/features/preview/ai_picture.dart';
import 'package:night_call/features/preview/picture_choice_sheet.dart';
import 'package:night_call/features/preview/story_preview_screen.dart';
import 'package:night_call/models/story.dart';
import 'package:night_call/services/analytics.dart';
import 'package:night_call/services/analytics_stub.dart';
import 'package:night_call/services/file_download.dart';
import 'package:night_call/services/library.dart';
import 'package:night_call/services/picture_service.dart';
import 'package:night_call/services/voice_service.dart';
import 'package:night_call/widgets/dial_send_button.dart';
import 'package:night_call/widgets/mic_button.dart';
import 'package:night_call/widgets/open_book.dart' show PictureSpread;
import 'package:night_call/widgets/paper_page.dart' show koreanDate;
import 'package:night_call/widgets/picture_download_button.dart';

import 'support/fakes.dart';

void main() {
  late FakeAi ai;
  late FakeSound sound;
  late MemoryStore store;
  late Library library;
  late FakeVoice voice;

  setUp(() {
    voice = FakeVoice();
    CallScreen.privacyAccepted = false;
    ai = FakeAi();
    sound = FakeSound();
    store = MemoryStore();
    library = Library(store);
  });

  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(
      NightCallApp(
        aiService: ai,
        library: library,
        soundPlayer: sound,
        voice: voice,
      ),
    );
    await tester.pump();
  }

  /// 대문을 눌러 정원 안의 대화 화면까지 들어간다.
  Future<void> answer(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel(GateScreen.gateLabel));
    await tester.pump();
    await tester.pump(GateScreen.enterDuration);
    // 정원 화면은 나타난 다음 프레임부터 또렷해지므로 두 번에 나눠 시간을 흘린다.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 700));
  }

  Future<void> open(WidgetTester tester) async {
    await launch(tester);
    await answer(tester);
  }

  // 막 떠오르기 시작한 말은 아직 높이가 0이라 화면 밖으로 쳐진다.
  Finder said(String text) => find.descendant(
    of: find.byType(RisingWords),
    matching: find.text(text, skipOffstage: false),
    skipOffstage: false,
  );

  // 타이머와 점 애니메이션이 계속 돌기 때문에 pumpAndSettle 대신 시간을 흘린다.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> type(WidgetTester tester, String text) =>
      tester.enterText(find.byType(TextField), text);

  String inputText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  Future<void> send(WidgetTester tester, String words) async {
    await type(tester, words);
    await tester.tap(find.byType(DialSendButton));
    await tester.pump();
  }

  Future<void> hangUp(WidgetTester tester) async {
    await tester.tap(find.text(CallHeader.makePageLabel));
    await settle(tester);
  }

  /// 한마디 남기고 끊어 미리보기 화면까지 간다.
  Future<void> talkAndHangUp(WidgetTester tester, String words) async {
    await open(tester);
    await send(tester, words);
    ai.reply('그러셨군요.');
    await settle(tester);
    await hangUp(tester);
  }

  Future<void> press(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await settle(tester);
    await tester.tap(find.text(label));
    await settle(tester);
  }

  /// 오늘의 페이지에서 뒤로 가면 방금의 대화창으로 돌아간다(2026-12-10 사용자 요청).
  Future<void> backToCall(WidgetTester tester) async {
    await tester.tap(find.byTooltip(StoryPreviewScreen.backToCallLabel));
    await settle(tester);
  }

  testWidgets('넓은 화면에서는 하나의 휴대전화 틀이 어느 화면에서나 같은 크기·자리에 있다', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await launch(tester);
    Rect frame() => tester.getRect(find.byType(Navigator).first);
    final opening = frame();
    // 430×932 비율을 지키며 창 높이에 맞게 줄어 가운데에 놓인다.
    expect(opening.center.dx, closeTo(700, 1));
    expect(opening.width / opening.height, closeTo(430 / 932, 0.01));
    expect(opening.height, lessThanOrEqualTo(1000 - 48 + 1));

    await tester.tap(find.bySemanticsLabel(GateScreen.booksLabel));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(frame(), opening);

    await tester.tap(find.bySemanticsLabel(RegExp('다이어리 펼쳐보기')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(frame(), opening);
    await tester.pump(const Duration(seconds: 1));
    expect(frame(), opening);
  });

  testWidgets('휴대전화 크기 화면에서는 기기 화면을 그대로 채운다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await launch(tester);
    expect(
      tester.getRect(find.byType(Navigator).first),
      const Rect.fromLTWH(0, 0, 390, 844),
    );
  });

  testWidgets('대문을 지나도 언덕 위 사람은 제자리이고, 머리줄과 입력줄만 자리 잡는다', (tester) async {
    await launch(tester);
    final before = tester.getRect(find.byType(StandingFigure));

    await tester.tap(find.bySemanticsLabel(GateScreen.gateLabel));
    await tester.pump();
    await tester.pump(GateScreen.enterDuration);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump();
    expect(find.byType(CallScreen), findsOneWidget);
    expect(tester.getRect(find.byType(StandingFigure)), before);
    // 막 들어온 순간에는 입력줄이 아직 옅고, 곧 또렷해진다.
    final early = tester
        .widgetList<Opacity>(
          find.ancestor(
            of: find.byType(Composer),
            matching: find.byType(Opacity),
          ),
        )
        .first
        .opacity;
    expect(early, lessThan(0.5));
    await tester.pump(const Duration(milliseconds: 800));
    final later = tester
        .widgetList<Opacity>(
          find.ancestor(
            of: find.byType(Composer),
            matching: find.byType(Opacity),
          ),
        )
        .first
        .opacity;
    expect(later, 1);
    expect(tester.getRect(find.byType(StandingFigure)), before);
  });

  testWidgets('마이크는 입력창 왼쪽, 풍선은 오른쪽에 같은 높이로 놓인다', (tester) async {
    await open(tester);
    final field = tester.getRect(find.byType(TextField));
    final mic = tester.getRect(find.byType(MicButton));
    final send = tester.getRect(find.byType(DialSendButton));
    expect(mic.right, lessThanOrEqualTo(field.left));
    expect(send.left, greaterThanOrEqualTo(field.right));
    expect(mic.height, closeTo(send.height, 0.01));
    // 입력줄 종이가 아주 살짝 기울어 있어 양 끝의 높이가 1px 남짓 다를 수 있다.
    expect(mic.center.dy, closeTo(send.center.dy, 1.5));
    expect(mic.center.dy, closeTo(field.center.dy, 1));
  });

  testWidgets('화면 키보드가 올라오면 입력줄이 키보드 위로 올라와 쓰는 글이 보인다', (tester) async {
    // 휴대폰 화면(넓은 화면은 휴대폰 틀 안에 그려 키보드가 없다).
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final before = tester.getRect(find.byType(TextField));
    expect(before.bottom, lessThanOrEqualTo(screen.height));

    const keyboard = 320.0;
    tester.view.viewInsets = FakeViewPadding(
      bottom: keyboard * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    final after = tester.getRect(find.byType(TextField));
    expect(after.bottom, lessThanOrEqualTo(screen.height - keyboard));
    expect(after.height, closeTo(before.height, 0.01));
  });

  testWidgets('첫 화면은 닫힌 정원 대문이고 효과음 단추가 없다', (tester) async {
    await launch(tester);

    expect(find.byType(GardenGate), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.bySemanticsLabel(RegExp('효과음')), findsNothing);
    expect(find.bySemanticsLabel(GateScreen.booksLabel), findsOneWidget);

    // 다이어리·설정 단추는 56 크기이고 서로, 가운데 단추와도 겹치지 않으며 화면 안에 있다.
    final screen = tester.getRect(find.byType(GateScreen));
    final books = tester.getRect(find.bySemanticsLabel(GateScreen.booksLabel));
    final settings = tester.getRect(
      find.bySemanticsLabel(GateScreen.settingsLabel),
    );
    for (final icon in [Icons.menu_book_outlined, Icons.settings_outlined]) {
      final box = tester.widget<SizedBox>(
        find
            .ancestor(of: find.byIcon(icon), matching: find.byType(SizedBox))
            .first,
      );
      expect(box.width, 56);
      expect(box.height, 56);
    }
    for (final r in [books, settings]) {
      expect(
        screen.contains(r.topLeft) &&
            screen.contains(r.bottomRight - const Offset(1, 1)),
        isTrue,
      );
    }
    expect(books.overlaps(settings), isFalse);
    final middle = find.byType(FilledButton);
    if (middle.evaluate().isNotEmpty) {
      final m = tester.getRect(middle.first);
      expect(m.overlaps(books), isFalse);
      expect(m.overlaps(settings), isFalse);
    }

    // 효과음 단추는 숨겼지만 효과음은 기본으로 켜져 있다.
    await answer(tester);
    expect(sound.plays, greaterThan(0));
  });

  testWidgets('대화창에도 효과음 단추가 없고, 효과음은 기본으로 난다', (tester) async {
    await launch(tester);
    await answer(tester);
    expect(find.bySemanticsLabel(RegExp('효과음')), findsNothing);

    expect(sound.plays, greaterThan(0));
    await hangUp(tester);
  });

  testWidgets('오프닝의 설정 단추로 설정을 열고, 효과음을 끄면 저장되고 소리가 나지 않는다', (tester) async {
    await launch(tester);
    await tester.tap(find.bySemanticsLabel(GateScreen.settingsLabel));
    await settle(tester);
    expect(find.byType(DiarySettingsScreen), findsOneWidget);
    // 음성 입력 안내는 글 대신 ? 버튼의 GIF 로 본다(2026-12-15 사용자 요청).
    expect(find.text(DiarySettingsScreen.voiceNote), findsNothing);
    await tester.tap(find.byKey(const ValueKey('help-voice.gif')));
    await settle(tester);
    expect(
      find.bySemanticsLabel(DiarySettingsScreen.voiceNote),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('닫기'));
    await settle(tester);
    final soundSwitch = find.widgetWithText(
      SwitchListTile,
      DiarySettingsScreen.soundLabel,
    );
    expect(tester.widget<SwitchListTile>(soundSwitch).value, isTrue);

    await tester.tap(soundSwitch);
    await settle(tester);
    expect(tester.widget<SwitchListTile>(soundSwitch).value, isFalse);
    expect(library.soundEnabled, isFalse);

    // 앱을 다시 열어도 꺼져 있고, 대문을 열고 페이지를 만들어도 소리가 나지 않는다.
    library = Library(store);
    await tester.pumpWidget(const SizedBox());
    await launch(tester);
    sound.plays = 0;
    await answer(tester);
    await send(tester, '안녕');
    ai.reply('네.');
    await settle(tester);
    await hangUp(tester);
    expect(sound.plays, 0);
  });

  testWidgets('다이어리 안 설정에서도 같은 효과음 스위치를 쓴다', (tester) async {
    await launch(tester);
    await tester.tap(find.bySemanticsLabel(GateScreen.booksLabel));
    await settle(tester);
    await tester.tap(find.byTooltip(DiarySettingsScreen.title));
    await settle(tester);
    final soundSwitch = find.widgetWithText(
      SwitchListTile,
      DiarySettingsScreen.soundLabel,
    );
    await tester.tap(soundSwitch);
    await settle(tester);
    expect(library.soundEnabled, isFalse);
    // 다시 켜면 들어 볼 수 있게 한 번 울린다.
    sound.plays = 0;
    await tester.tap(soundSwitch);
    await settle(tester);
    expect(library.soundEnabled, isTrue);
    expect(sound.plays, 1);
  });

  testWidgets('오늘의 페이지에서 그림을 내려받고, 그림이 없으면 알린다', (tester) async {
    final names = <String>[];
    final original = FileDownload.save;
    FileDownload.save = (bytes, name, type) async {
      names.add(name);
      return true;
    };
    addTearDown(() => FileDownload.save = original);

    await talkAndHangUp(tester, '산책을 했어요');
    Future<void> download() async {
      // 오늘의 페이지에서는 날짜 옆의 다운로드 아이콘 하나다.
      final icon = find.byTooltip(PictureDownloadButton.label);
      expect(find.text(PictureDownloadButton.label), findsNothing);
      await tester.tap(icon);
      // 그림을 PNG 로 굽는 일은 실제 시간이 걸린다. 버튼이 다시 눌릴 때까지 기다린다.
      for (var i = 0; i < 50; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        final button = tester.widget<IconButton>(
          find.ancestor(of: icon, matching: find.byType(IconButton)).first,
        );
        if (button.onPressed != null) break;
      }
      await settle(tester);
    }

    // 페이지가 아직 만들어지지 않았다.
    await download();
    expect(find.text(PictureDownloadButton.noPictureNotice), findsOneWidget);
    expect(names, isEmpty);

    ai.page();
    await settle(tester);
    await download();
    expect(names, ['일필로_페이지_${dateKey(DateTime.now())}.png']);
    expect(find.text(PictureDownloadButton.startedNotice), findsOneWidget);
    // 내려받기는 저장이 아니다.
    expect(library.records, isEmpty);
  });

  testWidgets('대문을 여러 번 눌러도 한 번만 들어간다', (tester) async {
    await launch(tester);
    final gate = find.bySemanticsLabel(GateScreen.gateLabel);
    await tester.tap(gate);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(gate, warnIfMissed: false);
    await tester.pump(GateScreen.enterDuration);
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.byType(CallScreen), findsOneWidget);
  });

  testWidgets('정원에 들어가면 바로 대화 화면이고, 마이크로 말한 글은 확인한 뒤 보낸다', (tester) async {
    await open(tester);

    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(StandingFigure), findsOneWidget);
    // 상대의 말은 옅은 회색, 내 말은 색 글씨로 떠오른다.
    final greeting = tester.widget<Text>(
      said(CallController.openingLines.first),
    );
    expect(greeting.style!.color, RisingWords.voiceColor);

    await type(tester, '쓰던 글');
    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    // 처음에는 소리가 어디로 가는지 알리고 묻는다. 취소하면 듣지 않는다.
    expect(find.textContaining('기기 내 모드로만'), findsOneWidget);
    expect(find.textContaining('Render'), findsOneWidget);
    expect(find.textContaining('Gemini 무료 등급'), findsOneWidget);
    await tester.tap(find.text('취소'));
    await settle(tester);
    expect(voice.listening, isFalse);

    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    await tester.tap(find.text(CallScreen.privacyAction));
    await settle(tester);
    expect(voice.listening, isTrue);
    expect(voice.prepares, 1);
    expect(find.byType(TextField), findsNothing);
    expect(find.text(Composer.listeningNote), findsOneWidget);
    expect(find.bySemanticsLabel(MicButton.stopLabel), findsOneWidget);

    // 듣는 동안 들은 글이 바로 보이고, 보낼 수는 없다.
    voice.hear('카페에서');
    await tester.pump();
    expect(find.text('카페에서'), findsOneWidget);
    await tester.tap(find.byType(DialSendButton));
    await tester.pump();
    expect(ai.requests, isEmpty);
    voice.hear('카페에서 친구를 만났어요');
    await tester.pump();

    // 멈추면 들은 글이 쓰던 글 뒤에 붙어 바로 보내진다.
    await tester.tap(find.text(Composer.stopLabel));
    await settle(tester);
    expect(voice.stops, 1);
    expect(ai.requests.single.last.text, '쓰던 글 카페에서 친구를 만났어요');
    expect(inputText(tester), isEmpty);

    // 말로 보낸 글의 답은 읽어 준다.
    ai.reply('반가웠겠어요.');
    await settle(tester);
    expect(voice.spoken, ['반가웠겠어요.']);

    // 글로 보낸 말의 답은 읽지 않고, 두 번째에는 다시 묻지 않는다.
    await send(tester, '한 번 더');
    ai.reply('네.');
    await settle(tester);
    expect(voice.spoken, ['반가웠겠어요.']);
    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    expect(find.text(CallScreen.privacyAction), findsNothing);
    expect(voice.listening, isTrue);
    voice.finish('', VoiceError.denied);
    await settle(tester);
    expect(find.text(CallScreen.deniedNotice), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(ai.sessions.toSet(), hasLength(1));
  });

  testWidgets('기기 안 음성 인식이 없는 브라우저에서는 마이크를 끄고 글 입력을 안내한다', (tester) async {
    voice = FakeVoice(support: ListenSupport.unsupported);
    await open(tester);
    // 마이크는 흐리게 꺼진 모양이고, 눌러도 듣지 않는다. 클라우드 인식으로 넘기지 않는다.
    expect(find.bySemanticsLabel(MicButton.startLabel), findsNothing);
    await tester.tap(find.bySemanticsLabel(MicButton.offLabel));
    await settle(tester);
    expect(voice.listening, isFalse);
    expect(find.text(CallScreen.privacyAction), findsNothing);
    expect(find.text(CallScreen.unsupportedNotice), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('한국어 언어팩이 없으면 받을지 묻고, 받은 뒤에 마이크를 쓴다', (tester) async {
    voice = FakeVoice(support: ListenSupport.needsDownload);
    await open(tester);
    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    expect(find.text(CallScreen.downloadQuestion), findsOneWidget);
    await tester.tap(find.text('취소'));
    await settle(tester);
    expect(voice.installCalls, 0);

    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    await tester.tap(find.text(CallScreen.downloadAction));
    await settle(tester);
    expect(voice.installCalls, 1);
    expect(voice.listening, isFalse);
    expect(find.text(CallScreen.downloadedNotice), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    await tester.tap(find.text(CallScreen.privacyAction));
    await settle(tester);
    expect(voice.listening, isTrue);
  });

  testWidgets('언어팩을 받지 못하면 글로 적으라고 안내한다', (tester) async {
    voice = FakeVoice(support: ListenSupport.needsDownload, installs: false);
    await open(tester);
    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    await tester.tap(find.text(CallScreen.downloadAction));
    await settle(tester);
    expect(find.text(CallScreen.downloadFailedNotice), findsOneWidget);
    expect(voice.listening, isFalse);
  });

  testWidgets('기기 안 음성 인식이 도중에 안 된다고 하면 마이크를 끈다', (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    await tester.tap(find.text(CallScreen.privacyAction));
    await settle(tester);
    voice.finish('', VoiceError.unsupported);
    await settle(tester);
    expect(find.text(CallScreen.unsupportedNotice), findsOneWidget);
    expect(find.bySemanticsLabel(MicButton.offLabel), findsOneWidget);
  });

  testWidgets('음성 답변 파일이 없거나 소리를 못 만들면 글로 확인하라고 알린다', (tester) async {
    voice = FakeVoice(canSpeak: false);
    await open(tester);
    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    await tester.tap(find.text(CallScreen.privacyAction));
    await settle(tester);
    expect(voice.prepares, 0);
    voice.hear('산책했어요');
    voice.finish('산책했어요');
    await settle(tester);
    ai.reply('좋았겠어요.');
    await settle(tester);
    expect(voice.spoken, isEmpty);
    expect(find.text(CallScreen.speakOffNotice), findsOneWidget);
  });

  testWidgets('기기 안 목소리를 만들지 못하면 알린다', (tester) async {
    voice = FakeVoice(speaks: false);
    await open(tester);
    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    await tester.tap(find.text(CallScreen.privacyAction));
    await settle(tester);
    voice.hear('산책했어요');
    voice.finish('산책했어요');
    await settle(tester);
    ai.reply('좋았겠어요.');
    await settle(tester);
    expect(voice.spoken, ['좋았겠어요.']);
    expect(find.text(CallScreen.speakFailedNotice), findsOneWidget);
  });

  testWidgets('말이 3초 멈추면 받아쓰기를 끝내고 바로 보낸다', (tester) async {
    final events = <String>[];
    Analytics.push = (event, params) => events.add(
      params.isEmpty ? event : '$event ${params.values.join(',')}',
    );
    addTearDown(() => Analytics.push = pushWithPlatform);
    await open(tester);
    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    await tester.tap(find.text(CallScreen.privacyAction));
    await settle(tester);
    voice.hear('공원에서');
    await tester.pump(const Duration(seconds: 2));
    voice.hear('공원에서 산책했어요');
    await tester.pump(const Duration(seconds: 2));
    expect(voice.listening, isTrue);
    expect(ai.requests, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(voice.listening, isFalse);
    expect(ai.requests.single.last.text, '공원에서 산책했어요');
    expect(events, containsAllInOrder(['voice_start', 'voice_sent silence']));
    ai.reply('좋았겠어요.');
    await settle(tester);
    expect(events, contains('voice_reply played'));
  });

  testWidgets('세 문장을 말하면 기다리지 않고 바로 보낸다', (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    await tester.tap(find.text(CallScreen.privacyAction));
    await settle(tester);
    voice.hear('비가 왔다 우산을 잃어버렸어요');
    await tester.pump();
    expect(voice.listening, isTrue);
    voice.hear('비가 왔다 우산을 잃어버렸어요 그래도 괜찮았죠');
    await settle(tester);
    expect(voice.listening, isFalse);
    expect(ai.requests.single.last.text, '비가 왔다 우산을 잃어버렸어요 그래도 괜찮았죠');
  });

  testWidgets('들어가자마자 끊어도 된다', (tester) async {
    await launch(tester);
    await answer(tester);
    await tester.tap(find.text(CallHeader.makePageLabel));
    await settle(tester);

    expect(find.text(StoryPreviewScreen.emptyText), findsOneWidget);
  });

  testWidgets('키보드로도 대문을 연다', (tester) async {
    await launch(tester);
    // 첫 번째 Tab 은 대문에 닿는다.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump(GateScreen.enterDuration);
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.byType(CallScreen), findsOneWidget);
  });

  testWidgets('받은 뒤의 채팅에는 인사가 있고 서비스 이름이 없다', (tester) async {
    await open(tester);

    for (final line in CallController.openingLines) {
      expect(find.text(line), findsOneWidget);
    }
    // 머리줄: [날짜] [모양 아이콘] [일기 끝].
    final today = DateUtils.dateOnly(DateTime.now());
    expect(find.text(CallHeader.shortDate(today)), findsOneWidget);
    // 모양 아이콘은 글자 없이 아이콘만 보이고, 설명은 툴팁·스크린리더에 남는다.
    expect(find.text(CallHeader.lookLabel), findsNothing);
    expect(find.byTooltip(CallHeader.lookLabel), findsOneWidget);
    expect(find.bySemanticsLabel(CallHeader.lookLabel), findsOneWidget);
    expect(find.bySemanticsLabel('그림 테마'), findsNothing);
    expect(find.text('일기 끝'), findsOneWidget);
    expect(find.text('페이지 만들기'), findsNothing);
    expect(find.text('끊기'), findsNothing);
    expect(find.textContaining('Night Call'), findsNothing);
    expect(find.text(Composer.defaultNote), findsOneWidget);
  });

  testWidgets('통화 화면의 글자는 모두 에이투지체다', (tester) async {
    ai.mock = true;
    await launch(tester);
    await answer(tester);
    await send(tester, '발표를 했어요');

    final texts = tester.widgetList<RichText>(
      find.descendant(
        of: find.byType(CallScreen),
        matching: find.byType(RichText),
      ),
    );
    final fonts = {
      for (final text in texts)
        // 머리줄 단추의 아이콘은 글자가 아니다.
        if (text.text.style?.fontFamily != 'MaterialIcons')
          text.text.style?.fontFamily: text.text,
    };
    expect(fonts.keys, [NCFonts.chat], reason: '$fonts');
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style!.fontFamily, NCFonts.chat);
    expect(field.decoration!.hintStyle!.fontFamily, NCFonts.chat);
  });

  testWidgets('버튼으로 보내면 바로 올라가고 답이 이어진다', (tester) async {
    await open(tester);
    await send(tester, '  발표를 했어요  ');

    expect(said('발표를 했어요'), findsOneWidget);
    expect(find.bySemanticsLabel('답변을 기다리는 중'), findsOneWidget);
    expect(inputText(tester), isEmpty);
    final mine = tester.widget<Text>(said('발표를 했어요'));
    expect(RisingWords.userColors, contains(mine.style!.color));

    ai.reply('어떠셨어요?');
    await settle(tester);
    expect(said('어떠셨어요?'), findsOneWidget);
    expect(find.bySemanticsLabel('답변을 기다리는 중'), findsNothing);
  });

  testWidgets('전송 버튼은 풍선 그림만 보이고, 기다리는 동안 꺼진다', (tester) async {
    await open(tester);
    final button = find.byType(DialSendButton);
    final images = tester.widgetList<Image>(
      find.descendant(of: button, matching: find.byType(Image)),
    );
    expect(images.map((i) => (i.image as AssetImage).assetName), [
      DialSendButton.asset,
    ]);
    // 원·배경·테두리·그림자 없이 그림만 있다.
    expect(
      find.descendant(of: button, matching: find.byType(DecoratedBox)),
      findsNothing,
    );
    expect(
      find.descendant(of: button, matching: find.byType(Material)),
      findsNothing,
    );
    expect(tester.getSize(button).width, greaterThanOrEqualTo(44));
    expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
    expect(
      tester.getSemantics(find.bySemanticsLabel(DialSendButton.label)),
      matchesSemantics(
        label: DialSendButton.label,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );

    await send(tester, '보낼게요');
    expect(ai.requests, hasLength(1));
    expect(
      tester.widget<DialSendButton>(button).onPressed,
      isNull,
      reason: '답을 기다리는 동안에는 보낼 수 없다',
    );
    ai.reply('네.');
    await settle(tester);
    expect(tester.widget<DialSendButton>(button).onPressed, isNotNull);
  });

  testWidgets('Enter 로도 보낸다', (tester) async {
    await open(tester);
    await type(tester, '좋은 하루였어요');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();

    expect(ai.requests, hasLength(1));
    expect(said('좋은 하루였어요'), findsOneWidget);
  });

  testWidgets('Enter 로 보낸 뒤에도 입력창이 열려 있어 이어서 보낸다', (tester) async {
    await open(tester);
    for (final words in ['첫 번째 말', '두 번째 말']) {
      await type(tester, words);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await settle(tester);
      expect(tester.testTextInput.hasAnyClients, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      ai.reply('네.');
      await settle(tester);
    }

    expect(ai.requests, hasLength(2));
    expect(ai.requests.last.map((m) => m.text), contains('두 번째 말'));
  });

  testWidgets('빈 글은 보내지 않고, 기다리는 동안 겹쳐 보내지 않는다', (tester) async {
    await open(tester);
    await send(tester, '   ');
    expect(ai.requests, isEmpty);

    await send(tester, '첫 번째');
    await type(tester, '두 번째');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();

    expect(ai.requests, hasLength(1));
    expect(inputText(tester), '두 번째');
  });

  List<String> lastRequest() => [
    for (final m in ai.requests.last) '${m.role.name}:${m.text}',
  ];

  testWidgets('앞선 이야기와 고쳐 말한 것이 같은 통화의 기록으로 함께 간다', (tester) async {
    await open(tester);
    await send(tester, '친구랑 카페에 갔어요');
    ai.reply('카페에서 어떤 일이 있었어요?');
    await settle(tester);
    await send(tester, '아니, 친구 말고 동생이랑요');

    expect(lastRequest(), [
      for (final line in CallController.openingLines) 'assistant:$line',
      'user:친구랑 카페에 갔어요',
      'assistant:카페에서 어떤 일이 있었어요?',
      'user:아니, 친구 말고 동생이랑요',
    ]);
    ai.reply('아, 동생분과 가셨군요.');
    await settle(tester);
    await send(tester, '네');
    expect(lastRequest().last, 'user:네');
    expect(lastRequest(), contains('assistant:아, 동생분과 가셨군요.'));
    expect(ai.sessions.toSet(), hasLength(1));
  });

  testWidgets('답을 기다리는 동안 마이크로 바꿔도 답과 써 둔 글이 이어진다', (tester) async {
    await open(tester);
    await send(tester, '비가 왔어요');
    await type(tester, '우산을 같이 썼어요');

    await tester.tap(find.bySemanticsLabel(MicButton.startLabel));
    await settle(tester);
    await tester.tap(find.text(CallScreen.privacyAction));
    await settle(tester);
    expect(voice.listening, isTrue);
    ai.reply('누구랑 같이 쓰셨어요?');
    await settle(tester);
    expect(said('누구랑 같이 쓰셨어요?'), findsOneWidget);
    expect(said('비가 왔어요'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(MicButton.stopLabel));
    await settle(tester);
    expect(inputText(tester), '우산을 같이 썼어요');
    // 기다리는 동안 써 둔 글을 그대로 보낸다.
    await tester.tap(find.byType(DialSendButton));
    await tester.pump();
    expect(inputText(tester), isEmpty);
    expect(lastRequest().skip(CallController.openingLines.length), [
      'user:비가 왔어요',
      'assistant:누구랑 같이 쓰셨어요?',
      'user:우산을 같이 썼어요',
    ]);
  });

  testWidgets('실패한 뒤 다시 보내도 앞선 대화가 그대로 이어진다', (tester) async {
    await open(tester);
    await send(tester, '산책을 했어요');
    ai.reply('어디로 걸으셨어요?');
    await settle(tester);
    await send(tester, '한강까지요');
    ai.fail('AI 서버에 연결하지 못했어요.');
    await settle(tester);
    expect(inputText(tester), '한강까지요');
    expect(said('어디로 걸으셨어요?'), findsOneWidget);

    await tester.tap(find.byType(DialSendButton));
    await settle(tester);
    expect(lastRequest().skip(CallController.openingLines.length), [
      'user:산책을 했어요',
      'assistant:어디로 걸으셨어요?',
      'user:한강까지요',
    ]);
    expect(find.text('AI 서버에 연결하지 못했어요.'), findsNothing);
  });

  testWidgets('실패하면 쪽지를 거두고 글을 되돌려 준다', (tester) async {
    await open(tester);
    await send(tester, '힘들었어요');

    ai.fail('AI 서버에 연결하지 못했어요.');
    await settle(tester);

    expect(said('힘들었어요'), findsNothing);
    expect(inputText(tester), '힘들었어요');
    expect(find.text('AI 서버에 연결하지 못했어요.'), findsOneWidget);
    // 보내지 못한 말만 있으면 보관하지 않는다.
    expect(library.drafts, isEmpty);
  });

  testWidgets('임시 응답 모드를 알려 준다', (tester) async {
    ai.mock = true;
    await open(tester);

    expect(find.text(Composer.mockNote), findsOneWidget);
  });

  testWidgets('서버가 AI를 쓸 수 없으면 처음부터 안내하고, 글은 계속 쓸 수 있다', (tester) async {
    const off = 'Gemini 무료 사용 한도에 닿아 AI 답변 요청을 멈췄어요. 결제는 시도하지 않아요.';
    ai.startNotice = off;
    await open(tester);

    expect(find.text(off), findsOneWidget);
    await type(tester, '산책했어요');
    expect(inputText(tester), '산책했어요');
  });

  testWidgets('답장을 받을 때 관련 있는 지난 기록과 대화 날짜를 함께 건넨다', (tester) async {
    await library.save(
      record(
        date: DateTime(2026, 11, 30),
        title: '면접 준비',
        body: '다음 주에 카페 알바 면접이 있어서 떨렸다.',
      ),
    );
    await library.save(
      record(
        date: DateTime(2026, 11, 29),
        title: '바다 산책',
        body: '동생과 바다를 걸었다.',
      ),
    );
    await open(tester);
    await send(tester, '오늘 면접을 보고 왔어요');

    final memories = ai.memoryRequests.single;
    expect(memories.map((m) => m.title), ['면접 준비']);
    expect(ai.todayRequests.single, isNotNull);
    ai.reply('어떠셨어요?');
    await settle(tester);
  });

  testWidgets('끊으면 글과 그림을 만들고 저장하면 다이어리에 담긴다', (tester) async {
    await talkAndHangUp(tester, '카페에 갔어요');

    expect(find.text(StoryPreviewScreen.loadingText), findsOneWidget);
    expect(ai.pageRequests.single.map((m) => m.text), contains('카페에 갔어요'));
    expect(library.records, isEmpty);

    ai.page();
    await settle(tester);
    expect(find.text('쏟아진 라떼'), findsOneWidget);
    expect(find.bySemanticsLabel('오늘의 실뜨기 그림'), findsOneWidget);
    expect(library.drafts.single.page, isNotNull);

    await tester.enterText(find.byType(TextField).first, '라떼가 쏟아진 날');
    await press(tester, StoryPreviewScreen.saveLabel);

    expect(library.records.single.page.title, '라떼가 쏟아진 날');
    expect(library.records.single.conversation, isNotEmpty);
    expect(library.drafts, isEmpty);
    expect(find.byType(MyBooksScreen), findsOneWidget);
    expect(find.textContaining('1쪽'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('그림은 고른 때에만 다시 만들고 실패하면 그대로 둔다', (tester) async {
    await talkAndHangUp(tester, '카페에 갔어요');
    ai.page();
    await settle(tester);
    final first = library.drafts.single.page!;

    await tester.enterText(find.byType(TextField).last, '비가 오는 길이었다.');
    await settle(tester);
    expect(ai.sceneRequests, isEmpty);
    expect(library.drafts.single.page!.seed, first.seed);

    // 다시 그리기는 꾸미기 패널을 열 뿐, 고르고 그리기 전에는 요청하지 않는다.
    await press(tester, StoryPreviewScreen.redrawLabel);
    expect(find.text(DecorPanel.title), findsOneWidget);
    expect(ai.sceneRequests, isEmpty);
    await press(tester, DecorPanel.drawLabel);
    expect(ai.sceneRequests.single.body, '비가 오는 길이었다.');
    expect(ai.decorRequests.single!.place, DecorChoices.defaultPlace);
    ai.failScene('그림을 만들지 못했어요.');
    await settle(tester);
    expect(library.drafts.single.page!.seed, first.seed);
    await press(tester, DecorPanel.cancelLabel);
    expect(library.drafts.single.page!.seed, first.seed);

    await press(tester, StoryPreviewScreen.redrawLabel);
    await press(tester, DecorPanel.drawLabel);
    ai.scene();
    await settle(tester);
    // 미리보기 없이 바로 새 그림으로 바뀐다.
    expect(find.text(DecorPanel.title), findsNothing);
    expect(library.drafts.single.page!.seed, first.seed + 1);
    expect(library.drafts.single.page!.scene.weather, 'rain');
    expect(library.drafts.single.page!.body, '비가 오는 길이었다.');
  });

  testWidgets('대화창에서 기록이 있는 날짜를 고르면 이어 쓸지 묻고, 그 날짜로 페이지를 만든다', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    // 이번 달 1일을 고른다. 오늘이 1일이면 고를 다른 날이 없다.
    if (today.day == 1) return;
    final first = DateTime(today.year, today.month);
    await library.save(record(date: first, title: '지난 이야기'));
    await open(tester);
    await send(tester, '저녁 이야기예요');
    ai.reply('그러셨군요.');
    await settle(tester);

    Future<void> pickFirst() async {
      await tester.tap(find.text(CallHeader.shortDate(today)));
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('1'),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('OK'));
      await settle(tester);
    }

    // 취소하면 날짜를 바꾸지 않는다.
    await pickFirst();
    expect(find.text(CallScreen.appendQuestion(first)), findsOneWidget);
    await tester.tap(find.text('취소'));
    await settle(tester);
    expect(find.text(CallHeader.shortDate(today)), findsOneWidget);

    await pickFirst();
    await tester.tap(find.text(CallScreen.appendLabel));
    await settle(tester);
    expect(find.text(CallHeader.shortDate(first)), findsOneWidget);
    expect(library.drafts.single.targetDate, first);

    // 페이지 만들기는 오늘의 페이지로 갈 뿐 저장하지 않는다.
    await hangUp(tester);
    expect(find.byType(StoryPreviewScreen), findsOneWidget);
    expect(find.text(koreanDate(first)), findsOneWidget);
    expect(library.records.single.page.title, '지난 이야기');
    expect(library.drafts.single.targetDate, first);

    // 대화창에서 이미 '추가하기'를 골랐으니 저장할 때는 다시 묻지 않고 잇는다.
    ai.page(body: '저녁에는 산책을 했다.');
    await settle(tester);
    await press(tester, StoryPreviewScreen.saveLabel);
    expect(find.text(StoryPreviewScreen.appendQuestion(first)), findsNothing);
    expect(library.records.single.page.title, '지난 이야기');
    expect(library.records.single.page.body, endsWith('저녁에는 산책을 했다.'));
    expect(library.drafts, isEmpty);
    expect(find.text(StoryPreviewScreen.appendedNotice), findsOneWidget);
  });

  testWidgets('대화창 아이콘은 캐릭터·배경 메뉴를 열고, 고른 값은 새로 읽어도 남는다', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip(CallHeader.lookLabel));
    await settle(tester);

    final sheet = find.byKey(const ValueKey('look-sheet'));
    expect(sheet, findsOneWidget);
    // 그림 테마는 대화창에서 빠졌다. 캐릭터와 배경만 고른다.
    expect(find.text(DecorPanel.themeTitle), findsNothing);
    expect(
      find.descendant(of: sheet, matching: find.text(LookEditor.coverLabel)),
      findsNothing,
    );
    await press(tester, '털실 고양이');
    expect(library.companion.key, 'cat');
    expect(Library(store).companion.key, 'cat');
    expect(ai.sceneRequests, isEmpty);

    await tester.tap(find.byTooltip(LookSheet.closeLabel));
    await settle(tester);
    expect(sheet, findsNothing);
    expect(find.byType(CallScreen), findsOneWidget);
  });

  testWidgets('오늘의 페이지에서 뒤로 가면 같은 대화와 적다 만 글, 고친 페이지가 그대로다', (tester) async {
    await open(tester);
    await send(tester, '카페에 갔어요');
    ai.reply('그러셨군요.');
    await settle(tester);
    await type(tester, '적다 만 말');
    await hangUp(tester);
    ai.page();
    await settle(tester);
    // 보관에 성공한 뒤에만 ‘임시저장되었어요’를 팝업으로만 보여 준다(2026-12-11 사용자 요청).
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text(StoryPreviewScreen.keptStatus),
      ),
      findsOneWidget,
    );
    expect(find.text(StoryPreviewScreen.keptStatus), findsOneWidget);
    expect(find.textContaining('다이어리에 저장’을 눌러야'), findsNothing);
    expect(find.textContaining('임시 보관한 페이지는'), findsNothing);
    // 털실/자수 화풍 버튼을 두지 않는다.
    expect(find.text('자수'), findsNothing);
    expect(find.text('털실'), findsNothing);
    expect(find.text(StoryPreviewScreen.saveLabel), findsOneWidget);

    // 글을 고칠 때마다 다시 띄우지 않는다.
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.text(StoryPreviewScreen.keptStatus), findsNothing);

    await tester.enterText(find.byType(TextField).first, '고친 제목');
    await settle(tester);
    expect(find.text(StoryPreviewScreen.keptStatus), findsNothing);
    await tester.tap(find.byTooltip(StoryPreviewScreen.backToCallLabel));
    await settle(tester);

    expect(find.byType(CallScreen), findsOneWidget);
    expect(said('카페에 갔어요'), findsOneWidget);
    expect(said('그러셨군요.'), findsOneWidget);
    expect(inputText(tester), '적다 만 말');
    expect(library.drafts.single.page!.title, '고친 제목');

    // 다시 일기 끝을 누르면 다시 만들지 않고 고친 페이지를 그대로 보여 준다.
    final asked = ai.pageRequests.length;
    await hangUp(tester);
    expect(ai.pageRequests.length, asked);
    expect(find.text('고친 제목'), findsOneWidget);
  });

  testWidgets('대화로 돌아가 더 이야기하면 그 내용까지 담아 페이지를 새로 만든다', (tester) async {
    await talkAndHangUp(tester, '카페에 갔어요');
    ai.page();
    await settle(tester);
    await backToCall(tester);

    await send(tester, '저녁엔 산책도 했어요');
    ai.reply('좋았겠네요.');
    await settle(tester);
    expect(library.drafts.single.page, isNull);

    final asked = ai.pageRequests.length;
    await hangUp(tester);
    expect(ai.pageRequests.length, asked + 1);
    expect(
      ai.pageRequests.last.map((m) => m.text),
      containsAll(['카페에 갔어요', '저녁엔 산책도 했어요']),
    );
    ai.page(title: '카페와 산책', body: '카페에 갔다. 저녁엔 산책도 했다.');
    await settle(tester);
    expect(find.text('카페와 산책'), findsOneWidget);
    expect(library.drafts.single.page!.title, '카페와 산책');
  });

  testWidgets('임시 보관에 실패하면 보관됐다고 쓰지 않는다', (tester) async {
    await talkAndHangUp(tester, '안녕');
    store.failWrites = true;
    ai.page();
    await settle(tester);
    expect(find.text(StoryPreviewScreen.keptStatus), findsNothing);
    expect(find.text(StoryPreviewScreen.keepFailedStatus), findsOneWidget);
  });

  testWidgets('오늘의 페이지 그림을 끄면 그림 없이 만들고, 다이어리에서 만들거나 버린다', (tester) async {
    await library.setTodayPictureOn(false);
    await talkAndHangUp(tester, '카페에 갔어요');
    ai.page();
    await settle(tester);

    expect(library.drafts.single.page!.noPicture, isTrue);
    expect(ai.sceneRequests, isEmpty);
    expect(find.text(StoryPreviewScreen.redrawLabel), findsNothing);
    // 그림을 꺼 두었다는 안내 문구는 두지 않는다(2026-12-11 사용자 요청).
    expect(find.textContaining('오늘의 페이지 그림’을 꺼'), findsNothing);
    // 빈 그림 자리와 그림 다운로드 아이콘을 두지 않는다(2026-12-11 사용자 요청).
    expect(find.byType(PictureSpread), findsNothing);
    expect(find.byTooltip(PictureDownloadButton.label), findsNothing);
    await press(tester, StoryPreviewScreen.saveLabel);
    expect(library.records.single.page.noPicture, isTrue);
    // 설정은 새로 읽어도 꺼진 채다.
    expect(Library(store).todayPictureOn, isFalse);
  });

  testWidgets('오늘의 페이지에서 오프닝으로 나가면 임시저장되었다고 알리고 초안이 남는다', (tester) async {
    await talkAndHangUp(tester, '카페에 갔어요');
    ai.page();
    await settle(tester);
    expect(find.text('오늘도 수놓았어요'), findsNothing);
    expect(find.text(StoryPreviewScreen.keptStatus), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '고친 제목');
    await settle(tester);
    await tester.tap(find.byTooltip(StoryPreviewScreen.leaveLabel));
    await settle(tester);
    expect(find.byType(StoryPreviewScreen), findsNothing);
    expect(find.bySemanticsLabel(GateScreen.gateLabel), findsOneWidget);
    expect(find.text(StoryPreviewScreen.keptNotice), findsOneWidget);
    expect(library.drafts.single.page!.title, '고친 제목');
    expect(library.records, isEmpty);
  });

  testWidgets('오늘의 페이지 그림을 끄면 AI 그림 요청을 보내지 않는다', (tester) async {
    final picturer = FakePictureAi();
    ai = picturer;
    await library.setTodayPictureOn(false);
    await talkAndHangUp(tester, '카페에 갔어요');
    ai.page();
    await settle(tester);
    expect(picturer.pictureRequests, isEmpty);
    expect(library.drafts.single.page!.imageId, isNull);
  });

  testWidgets('AI 그림을 만들면 초안에 붙이고, 저장하면 기록에 남는다', (tester) async {
    final picturer = FakePictureAi();
    ai = picturer;
    await talkAndHangUp(tester, '카페에 갔어요');
    ai.page();
    await settle(tester);
    expect(picturer.pictureRequests, hasLength(1));
    expect(picturer.pictureRequests.single.diaryId, library.defaultDiaryId);
    final id = library.drafts.single.page!.imageId;
    expect(id, isNotNull);
    expect(find.text(AiPicture.doneNotice), findsOneWidget);
    expect(
      tester.widget<PictureSpread>(find.byType(PictureSpread)).imageId,
      id,
    );
    await press(tester, StoryPreviewScreen.saveLabel);
    expect(library.records.single.page.imageId, id);
  });

  testWidgets('AI 그림이 무료 한도로 실패하면 털실 그림을 두고 까닭을 알린다', (tester) async {
    final picturer = FakePictureAi()
      ..failWith = const PictureException(PictureFailure.limit, '');
    ai = picturer;
    await talkAndHangUp(tester, '카페에 갔어요');
    ai.page();
    await settle(tester);
    expect(picturer.pictureRequests, hasLength(1));
    expect(library.drafts.single.page!.imageId, isNull);
    expect(
      find.text(
        '${AiPicture.failureText(PictureFailure.limit)} ${AiPicture.yarnNote}',
      ),
      findsOneWidget,
    );
    final spread = tester.widget<PictureSpread>(find.byType(PictureSpread));
    expect(spread.imageId, isNull);
    expect(spread.scene, isNotNull);
  });

  testWidgets('같은 날짜에 저장하면 먼저 묻고, 취소하면 아무것도 바꾸지 않는다', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    await library.save(record(date: today, title: '아침 이야기'));
    final before = library.records.single;
    await talkAndHangUp(tester, '저녁 이야기예요');
    ai.page(title: '저녁 이야기');
    await settle(tester);

    await press(tester, StoryPreviewScreen.saveLabel);
    expect(find.text(StoryPreviewScreen.appendQuestion(today)), findsOneWidget);
    expect(
      StoryPreviewScreen.appendQuestion(DateTime(2026, 12, 3)),
      '이 날짜에는 이미 기록이 있어요. 2026년 12월 3일 기록에 이어서 추가할까요?',
    );
    await press(tester, '취소');

    final after = library.records.single;
    expect(after.toJson(), before.toJson());
    // 초안은 지우지 않아 다른 날짜로 옮기거나 다시 추가할 수 있다.
    expect(library.drafts, isNotEmpty);
    expect(find.text(StoryPreviewScreen.saveLabel), findsOneWidget);
  });

  testWidgets('추가하기를 누르면 같은 날짜의 기존 기록 뒤에 잇는다', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    await library.save(record(date: today, title: '아침 이야기'));
    final before = library.records.single;
    final photoId = (await library.savePhoto(Uint8List.fromList([1, 2, 3])))!;
    await library.save(
      before.copyWith(
        pageDecor: JournalLayout(
          photos: [
            PhotoPlacement(x: 0.5, y: 0.6, width: 0.4, aspect: 1, id: photoId),
          ],
        ),
      ),
    );
    await talkAndHangUp(tester, '저녁 이야기예요');
    ai.page(title: '저녁 이야기', body: '저녁에는 산책을 했다.');
    await settle(tester);

    await press(tester, StoryPreviewScreen.saveLabel);
    await press(tester, StoryPreviewScreen.appendLabel);

    final after = library.records.single;
    expect(after.id, before.id);
    expect(after.date, before.date);
    expect(after.firstSavedAt, before.firstSavedAt);
    // 사용자가 정한 제목과 그림, 사진은 그대로다.
    expect(after.page.title, '아침 이야기');
    expect(after.page.scene.toJson(), before.page.scene.toJson());
    expect(library.photosFor(after), {
      photoId: [1, 2, 3],
    });
    expect(after.page.body, '${before.page.body}$appendSeparator저녁에는 산책을 했다.');
    expect(after.originalText, endsWith('저녁 이야기예요'));
    expect(library.drafts, isEmpty);
    expect(find.text(StoryPreviewScreen.appendedNotice), findsOneWidget);
  });

  testWidgets('같은 날짜에 그림이 있으면 기존·새 그림을 미리 보고 고른 한 장만 남긴다', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    // 기존 기록은 비 오는 그림이라 새 그림(카페)과 다르다.
    final morning = record(date: today, title: '아침 이야기');
    await library.save(
      morning.withPage(
        morning.page.copyWith(scene: rainScene, seed: 3),
        morning.updatedAt,
      ),
    );
    final before = library.records.single;
    await talkAndHangUp(tester, '저녁 이야기예요');
    ai.page(title: '저녁 이야기', body: '저녁에는 산책을 했다.');
    await settle(tester);
    final fresh = library.drafts.single.page!;
    expect(fresh.scene.toJson(), isNot(before.page.scene.toJson()));

    // 기본은 기존 그림을 남긴다. 화면에도 기존 그림이 보인다.
    expect(find.text(StoryPreviewScreen.samePictureHint), findsOneWidget);
    const chooser =
        '${StoryPreviewScreen.choosePictureLabel} · ${PictureChoiceSheet.existingLabel}';
    expect(find.text(chooser), findsOneWidget);
    expect(find.bySemanticsLabel('이 날짜의 기존 그림'), findsOneWidget);

    await press(tester, chooser);
    expect(find.byType(PictureChoiceSheet), findsOneWidget);
    // 두 그림을 나란히 미리 본다.
    expect(
      find.descendant(
        of: find.byType(PictureChoiceSheet),
        matching: find.byType(PictureSpread),
      ),
      findsNWidgets(2),
    );
    expect(find.bySemanticsLabel('기존 그림 고르기'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('새 그림 고르기'));
    await settle(tester);
    expect(find.byType(PictureChoiceSheet), findsNothing);
    expect(
      find.text(
        '${StoryPreviewScreen.choosePictureLabel} · ${PictureChoiceSheet.freshLabel}',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('오늘의 실뜨기 그림'), findsOneWidget);

    await press(tester, StoryPreviewScreen.saveLabel);
    await press(tester, StoryPreviewScreen.appendLabel);

    // 날짜마다 그림은 한 장: 새 그림으로 바뀌고, 글은 기존 기록 뒤에 잇는다.
    final after = library.records.single;
    expect(after.id, before.id);
    expect(after.page.scene.toJson(), fresh.scene.toJson());
    expect(after.page.seed, fresh.seed);
    expect(after.page.style, fresh.style);
    expect(after.page.title, '아침 이야기');
    expect(after.page.body, '${before.page.body}$appendSeparator저녁에는 산책을 했다.');
    expect(after.originalText, endsWith('저녁 이야기예요'));
  });

  testWidgets('이어 붙인 본문이 너무 길면 저장하지 않고 알려 준다', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    await library.save(
      record(date: today, title: '아침 이야기', body: '가' * (maxBodyLength - 5)),
    );
    final before = library.records.single.toJson();
    await talkAndHangUp(tester, '저녁 이야기예요');
    ai.page(body: '저녁에는 산책을 했다.');
    await settle(tester);

    await press(tester, StoryPreviewScreen.saveLabel);
    await press(tester, StoryPreviewScreen.appendLabel);

    expect(find.text(StoryPreviewScreen.appendTooLong), findsOneWidget);
    expect(library.records.single.toJson(), before);
    expect(library.drafts, isNotEmpty);
  });

  testWidgets('제목을 비워 저장하면 글을 잃지 않고 기본 제목을 쓴다', (tester) async {
    await talkAndHangUp(tester, '카페에 갔어요');
    ai.page(title: '');
    await settle(tester);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      defaultTitle,
    );

    await tester.enterText(find.byType(TextField).first, '  ');
    await press(tester, StoryPreviewScreen.saveLabel);

    expect(library.records.single.page.title, defaultTitle);
    expect(library.records.single.page.body, '친구와 카페에서 한참 웃었다.');
  });

  testWidgets('저장에 실패하면 글을 남기고 알려 준다', (tester) async {
    await talkAndHangUp(tester, '카페에 갔어요');
    ai.page();
    await settle(tester);
    store.failWrites = true;

    await press(tester, StoryPreviewScreen.saveLabel);

    expect(find.text(StoryPreviewScreen.saveFailed), findsOneWidget);
    expect(find.text('쏟아진 라떼'), findsOneWidget);
    expect(library.records, isEmpty);
  });

  testWidgets('이야기 없이 끊으면 페이지를 만들지 않는다', (tester) async {
    await open(tester);
    await hangUp(tester);

    expect(find.text(StoryPreviewScreen.emptyText), findsOneWidget);
    expect(ai.pageRequests, isEmpty);
    expect(library.drafts, isEmpty);
  });

  testWidgets('생성에 실패해도 대화는 남고 다시 시도할 수 있다', (tester) async {
    await talkAndHangUp(tester, '힘들었어요');
    ai.failPage('페이지를 만들지 못했어요.');
    await settle(tester);
    expect(find.text('페이지를 만들지 못했어요.'), findsOneWidget);
    expect(library.drafts.single.hasStory, isTrue);

    await press(tester, StoryPreviewScreen.retryLabel);
    ai.page();
    await settle(tester);
    expect(find.text('쏟아진 라떼'), findsOneWidget);
  });

  testWidgets('통화 중에도 말이 보관되고, 나중에 내 책에서 이어 만든다', (tester) async {
    await open(tester);
    await send(tester, '산책을 했어요');
    expect(library.drafts.single.messages.last.text, '산책을 했어요');

    await hangUp(tester);
    ai.failPage('서버에 연결하지 못했어요.');
    await settle(tester);

    // 앱을 다시 연 것처럼 저장소에서 새로 읽는다.
    library = Library(store);
    await tester.pumpWidget(const SizedBox());
    await launch(tester);
    await tester.tap(find.bySemanticsLabel(GateScreen.booksLabel));
    await settle(tester);
    expect(find.text('산책을 했어요'), findsOneWidget);

    await press(tester, MyBooksScreen.resumeLabel);
    ai.page(title: '산책');
    await settle(tester);
    await press(tester, StoryPreviewScreen.saveLabel);

    expect(library.records.single.page.title, '산책');
    expect(library.drafts, isEmpty);
    expect(find.byType(MyBooksScreen), findsOneWidget);
  });

  testWidgets('대화창의 사람을 누르면 다가간 뒤 다이어리가 열리고, 뒤로 가면 오프닝으로 간다', (tester) async {
    await open(tester);
    await send(tester, '산책을 했어요');
    ai.reply('좋았겠어요.');
    await settle(tester);

    double zoom() {
      final stage = find.descendant(
        of: find.byType(CallScreen),
        matching: find.byType(ConversationStage),
      );
      final transform = tester.widget<Transform>(
        find.ancestor(of: stage, matching: find.byType(Transform)).first,
      );
      return transform.transform.getMaxScaleOnAxis();
    }

    expect(zoom(), 1);
    await tester.tap(find.bySemanticsLabel(ConversationStage.figureLabel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // 다가가는 중에는 아직 대화창이다.
    expect(zoom(), greaterThan(1.2));
    expect(find.byType(MyBooksScreen), findsNothing);

    await settle(tester);
    expect(find.byType(MyBooksScreen), findsOneWidget);
    // 대화는 보관되고, 아직 저장하지 않는다.
    expect(library.drafts.single.hasStory, isTrue);
    expect(library.records, isEmpty);

    // 뒤로 가면 대화창이 아니라 오프닝(대문)으로 간다. 대화는 보관돼 있다.
    Navigator.of(tester.element(find.byType(MyBooksScreen))).pop();
    await settle(tester);
    expect(find.byType(MyBooksScreen), findsNothing);
    expect(find.byType(CallScreen), findsNothing);
    expect(find.bySemanticsLabel(GateScreen.gateLabel), findsOneWidget);
    expect(library.drafts.single.hasStory, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('다이어리에서 새 기록을 시작하면 바로 대화창으로 간다', (tester) async {
    await launch(tester);
    await tester.tap(find.bySemanticsLabel(GateScreen.booksLabel));
    await settle(tester);

    await press(tester, MyBooksScreen.startLabel);

    expect(find.byType(MyBooksScreen), findsNothing);
    expect(find.byType(CallScreen), findsOneWidget);
    expect(find.byType(Composer), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('버리면 통화 내용도 지운다', (tester) async {
    await talkAndHangUp(tester, '안녕');
    ai.page();
    await settle(tester);

    await press(tester, StoryPreviewScreen.discardLabel);
    await tester.tap(find.text('버리기'));
    await settle(tester);

    expect(library.drafts, isEmpty);
    expect(find.bySemanticsLabel(GateScreen.gateLabel), findsOneWidget);
  });

  testWidgets('만드는 중에 대화로 돌아가도 문제가 없고, 결과는 보관해 다시 만들지 않는다', (tester) async {
    await talkAndHangUp(tester, '안녕');
    await backToCall(tester);
    ai.page();
    await settle(tester);

    expect(find.byType(CallScreen), findsOneWidget);
    expect(library.drafts.single.page, isNotNull);
    expect(tester.takeException(), isNull);

    final asked = ai.pageRequests.length;
    await hangUp(tester);
    expect(ai.pageRequests.length, asked);
    expect(find.text('쏟아진 라떼'), findsOneWidget);
  });

  testWidgets('임시 페이지 표시와 도움 안내를 보여준다', (tester) async {
    ai.mock = true;
    await talkAndHangUp(tester, '힘들어요');
    ai.page(supportNotice: '자살예방상담전화 109');
    await settle(tester);

    expect(find.text('자살예방상담전화 109'), findsOneWidget);
    expect(find.text(StoryPreviewScreen.mockNote), findsOneWidget);
  });

  testWidgets('끊은 뒤 늦게 온 답은 새 통화에 섞이지 않는다', (tester) async {
    await open(tester);
    await send(tester, '지난 통화의 말');
    await hangUp(tester);
    expect(find.byType(CallScreen), findsNothing);
    // 답을 기다리던 말도 페이지 재료에 담긴다.
    expect(ai.pageRequests.single.last.text, '지난 통화의 말');

    ai.page();
    await settle(tester);
    // 페이지를 버려 대화를 마친 뒤 새로 대문을 열면 새 대화다.
    await press(tester, StoryPreviewScreen.discardLabel);
    await tester.tap(find.text('버리기'));
    await settle(tester);
    await answer(tester);
    expect(said('지난 통화의 말'), findsNothing);

    ai.reply('늦게 온 답');
    await settle(tester);
    expect(said('늦게 온 답'), findsNothing);
    expect(find.byType(RisingLine), findsNWidgets(2));

    await send(tester, '새 통화');
    expect(ai.sessions.last, isNot(ai.sessions.first));
  });

  testWidgets('좁은 화면에서도 긴 글이 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await open(tester);
    await send(tester, '아주 긴 이야기 ' * 60);
    await settle(tester);
    expect(tester.takeException(), isNull);

    await hangUp(tester);
    ai.page(title: '긴 제목 ' * 6, supportNotice: '도움 안내 ' * 20);
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
