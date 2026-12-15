import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/features/decorate/decor_panel.dart';
import 'package:night_call/app/app.dart';
import 'package:night_call/app/theme/typography.dart';
import 'package:night_call/features/books/book_cover.dart';
import 'package:night_call/features/books/book_viewer.dart';
import 'package:night_call/features/books/diary_book_screen.dart';
import 'package:night_call/features/books/diary_page.dart';
import 'package:night_call/features/books/diary_settings_screen.dart';
import 'package:night_call/features/books/edit_page_screen.dart';
import 'package:night_call/features/books/my_books_screen.dart';
import 'package:night_call/features/books/page_actions.dart';
import 'package:night_call/features/garden/gate_screen.dart';
import 'package:night_call/models/story.dart';
import 'package:night_call/services/file_download.dart';
import 'package:night_call/services/library.dart';
import 'package:night_call/widgets/picture_download_button.dart';

import 'support/fakes.dart';

void main() {
  late FakeAi ai;
  late MemoryStore store;
  late Library library;

  setUp(() async {
    ai = FakeAi();
    store = MemoryStore();
    library = Library(store);
    // 저장 순서와 상관없이 날짜순으로 보여야 한다.
    await library.save(
      record(date: DateTime(2026, 12, 4), title: '작은 선물', body: '리본 상자를 받았다.'),
    );
    await library.save(record(date: DateTime(2026, 12, 1)));
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> pressText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await settle(tester);
    await tester.tap(find.text(text));
    await settle(tester);
  }

  Future<void> openBooks(WidgetTester tester) async {
    await tester.pumpWidget(
      NightCallApp(aiService: ai, library: library, soundPlayer: FakeSound()),
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(GateScreen.booksLabel));
    await settle(tester);
  }

  Future<void> openBook(WidgetTester tester, String title) async {
    final cover = find.bySemanticsLabel(RegExp('$title 펼쳐보기'));
    await tester.ensureVisible(cover);
    await settle(tester);
    await tester.tap(cover);
    // 표지가 넘어가고 종이가 촤르르 넘어간다.
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 1200));
    await settle(tester);
  }

  // 다이어리는 기본으로 내 원문을 보여 준다. 제목으로 쪽을 찾는 시험은 AI 정리글 보기로 바꾼다.
  Future<void> showSummaries() =>
      library.saveSettings(diaryLabel: '', journalShowsOriginal: false);

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byTooltip(BookViewer.nextLabel));
    await settle(tester);
  }

  Future<void> press(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await settle(tester);
    await tester.tap(find.text(label));
    await settle(tester);
  }

  Future<void> edit(WidgetTester tester, {String? title, String? body}) async {
    await press(tester, DiaryBookScreen.editLabel);
    if (title != null) {
      await tester.enterText(find.byType(TextField).first, title);
    }
    if (body != null) {
      await tester.enterText(find.byType(TextField).at(1), body);
    }
    await press(tester, EditPageScreen.saveLabel);
  }

  testWidgets('다이어리는 한 권이고, 실물 다이어리 사진 표지가 가운데 있다', (tester) async {
    await openBooks(tester);
    final photos = {
      for (final image in tester.widgetList<Image>(find.byType(Image)))
        if (image.image case AssetImage(:final assetName)
            when assetName.startsWith('assets/books/'))
          assetName,
    };
    expect(photos, {'assets/books/diary_leather.webp'});
    expect(find.text(MyBooksScreen.chapterLine), findsOneWidget);
    final cover = find.bySemanticsLabel(RegExp('다이어리 펼쳐보기'));
    expect(cover, findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('(일지|그림) 펼쳐보기')), findsNothing);
    final middle = tester.getSize(find.byType(MaterialApp)).width / 2;
    expect((tester.getCenter(cover).dx - middle).abs(), lessThan(2));
    // 새 기록 시작은 문구 바로 아래, 책 위에 있다.
    final line = tester.getRect(find.text(MyBooksScreen.chapterLine));
    final start = tester.getRect(find.text(MyBooksScreen.startLabel));
    expect(start.top, greaterThan(line.bottom));
    expect(start.top - line.bottom, lessThan(40));
    expect(start.bottom, lessThan(tester.getRect(cover).top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('표지를 연달아 눌러도 책은 한 번만 펼쳐진다', (tester) async {
    await openBooks(tester);
    final cover = find.bySemanticsLabel(RegExp('다이어리 펼쳐보기'));
    await tester.ensureVisible(cover);
    await settle(tester);
    await tester.tap(cover);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(cover, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 1600));
    await settle(tester);
    expect(find.byType(DiaryBookScreen), findsOneWidget);

    await tester.tap(find.byTooltip('다이어리로'));
    await settle(tester);
    expect(find.byType(DiaryBookScreen), findsNothing);
    expect(find.byType(MyBooksScreen), findsOneWidget);
  });

  testWidgets('넘기기 단추를 빠르게 눌러도 한 장씩 정확히 넘어간다', (tester) async {
    await library.save(
      record(date: DateTime(2026, 12, 6), title: '세 번째', body: '셋째 날.'),
    );
    await showSummaries();
    await openBooks(tester);
    await openBook(tester, '다이어리');
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.tap(find.byTooltip(BookViewer.nextLabel));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byTooltip(BookViewer.nextLabel));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byTooltip(BookViewer.nextLabel), warnIfMissed: false);
    await settle(tester);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('세 번째'), findsOneWidget);

    await tester.tap(find.byTooltip(BookViewer.previousLabel));
    await settle(tester);
    expect(find.text('2 / 3'), findsOneWidget);
  });

  testWidgets('손으로 밀면 책장이 넘어가고, 조금만 밀면 제자리로 돌아온다', (tester) async {
    await showSummaries();
    await openBooks(tester);
    await openBook(tester, '다이어리');
    final page = find.text('쏟아진 라떼');

    // 조금만 밀면 다시 펼쳐진다.
    await tester.drag(page, const Offset(-40, 0));
    await settle(tester);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('쏟아진 라떼'), findsOneWidget);

    // 충분히 밀면 다음 장이 드러난다.
    await tester.fling(page, const Offset(-300, 0), 1200);
    await settle(tester);
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('작은 선물'), findsOneWidget);

    // 오른쪽으로 밀면 앞 장이 다시 내려와 덮인다.
    await tester.fling(find.text('작은 선물'), const Offset(300, 0), 1200);
    await settle(tester);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('다이어리는 기본으로 내 원문을 날짜순으로 보여 준다', (tester) async {
    await openBooks(tester);
    expect(find.textContaining('2쪽'), findsOneWidget);
    await openBook(tester, '다이어리');
    // AI 제목·본문이 아니라 대화에서 직접 쓴 글이 보인다.
    expect(find.text('쏟아진 라떼'), findsNothing);
    expect(find.bySemanticsLabel('카페에 갔어요'), findsOneWidget);
    expect(find.text('2026년 12월 1일 화요일'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);

    await next(tester);
    expect(find.text('2 / 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('설정에서 AI 정리글로 바꾸면 제목과 본문이 보인다', (tester) async {
    await showSummaries();
    await openBooks(tester);
    await openBook(tester, '다이어리');
    expect(find.text('쏟아진 라떼'), findsOneWidget);
    await next(tester);
    expect(find.text('작은 선물'), findsOneWidget);
  });

  testWidgets('한 날짜의 쪽에서 글과 그림을 함께 본다', (tester) async {
    await openBooks(tester);
    await openBook(tester, '다이어리');
    // 글(내 원문)과 같은 날짜의 그림이 한 쪽에 있다.
    expect(find.bySemanticsLabel('카페에 갔어요'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('털실 그림')), findsOneWidget);
    expect(find.text(DiaryBookScreen.editLabel), findsOneWidget);
    expect(find.text(DiaryBookScreen.decorateLabel), findsOneWidget);
    expect(find.text(DiaryBookScreen.redrawLabel), findsOneWidget);
    // 예전의 글 보기 스위치는 없다. 글은 늘 줄 노트에 보인다.
    expect(find.byType(Switch), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('한 쪽은 날짜, 큰 그림, 글 순서로 이어지고 그림 한 장 안내는 없다', (tester) async {
    await openBooks(tester);
    await openBook(tester, '다이어리');
    final date = tester.getRect(find.text('2026년 12월 1일 화요일'));
    final picture = tester.getRect(find.bySemanticsLabel(RegExp('털실 그림')));
    final text = tester.getRect(find.bySemanticsLabel('카페에 갔어요'));
    expect(date.bottom, lessThanOrEqualTo(picture.top));
    expect(picture.bottom, lessThanOrEqualTo(text.top + 1));
    expect(find.textContaining('하루에 한 장'), findsNothing);
    // 그림은 쪽 너비를 거의 다 쓴다.
    final page = tester.getRect(find.byType(DiaryPage));
    expect(picture.width, greaterThan(page.width * 0.9));
    expect(tester.takeException(), isNull);
  });

  testWidgets('그림을 누르면 크게 보고, 닫으면 같은 쪽으로 돌아온다', (tester) async {
    await openBooks(tester);
    await openBook(tester, '다이어리');
    await next(tester);
    expect(find.text('2 / 2'), findsOneWidget);

    await tester.tap(
      find.bySemanticsLabel(RegExp('^${DiaryPage.openPictureLabel}')),
    );
    await settle(tester);
    expect(find.byType(PictureZoomScreen), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.byTooltip(PictureZoomScreen.closeLabel));
    await settle(tester);
    expect(find.byType(PictureZoomScreen), findsNothing);
    expect(find.text('2 / 2'), findsOneWidget);

    // 뒤로 가기로도 닫힌다.
    await tester.tap(
      find.bySemanticsLabel(RegExp('^${DiaryPage.openPictureLabel}')),
    );
    await settle(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
    navigator.pop();
    await settle(tester);
    expect(find.byType(PictureZoomScreen), findsNothing);
    expect(find.byType(DiaryBookScreen), findsOneWidget);
  });

  testWidgets('설정에서 고른 커버는 바로 바뀌고 이 브라우저에 남는다', (tester) async {
    await openBooks(tester);
    await tester.tap(find.byTooltip(DiarySettingsScreen.title));
    await settle(tester);
    await pressText(tester, BookKind.heartLock.title);
    expect(library.diaryCover, BookKind.heartLock);
    expect(Library(store).diaryCover, BookKind.heartLock);

    await tester.tap(find.byTooltip('다이어리로'));
    await settle(tester);
    final photos = {
      for (final image in tester.widgetList<Image>(find.byType(Image)))
        if (image.image case AssetImage(:final assetName)
            when assetName.startsWith('assets/books/'))
          assetName,
    };
    expect(photos, {'assets/books/diary_heart_lock.webp'});
  });

  testWidgets('다이어리에서 날짜·그림·꾸밈·글이 담긴 쪽 전체를 한 장으로 내려받고, 실패하면 알린다', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final saved = <(List<int>, String, String)>[];
    var succeed = true;
    final original = FileDownload.save;
    FileDownload.save = (bytes, name, type) async {
      saved.add((bytes, name, type));
      return succeed;
    };
    addTearDown(() => FileDownload.save = original);

    await openBooks(tester);
    await openBook(tester, '다이어리');

    Future<void> download() async {
      await tester.ensureVisible(find.text(PictureDownloadButton.label));
      await settle(tester);
      await tester.tap(find.text(PictureDownloadButton.label));
      // 그림을 PNG 로 굽는 일은 실제 시간이 걸린다. 버튼이 다시 눌릴 때까지 기다린다.
      for (var i = 0; i < 50; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        final button = tester.widget<ButtonStyleButton>(
          find.ancestor(
            of: find.text(PictureDownloadButton.label),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          ),
        );
        if (button.onPressed != null) break;
      }
      await settle(tester);
    }

    await download();
    final (bytes, name, type) = saved.single;
    expect(name, '일필로_페이지_2026-12-01.png');
    expect(type, 'image/png');
    // PNG 머리글
    expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
    // 쪽 전체(여백 포함 가로 572 × 2배). 세로는 그림(가로의 2/3)보다 길어 날짜와 글이 함께 담긴다.
    int word(int at) =>
        (bytes[at] << 24) |
        (bytes[at + 1] << 16) |
        (bytes[at + 2] << 8) |
        bytes[at + 3];
    const w =
        (PictureDownloadButton.exportWidth +
            PictureDownloadButton.exportMargin * 2) *
        PictureDownloadButton.exportScale;
    expect(word(16), w.round());
    expect(word(20), greaterThan(w * 1.0));
    // 화면 밖에 잠시 그린 쪽은 남지 않는다.
    expect(find.byType(DiaryPage), findsOneWidget);
    expect(find.text(PictureDownloadButton.startedNotice), findsOneWidget);
    // 그림 데이터는 서버로 가지 않는다.
    expect(ai.sceneRequests, isEmpty);
    expect(ai.decorRequests, isEmpty);

    succeed = false;
    await download();
    expect(find.text(PictureDownloadButton.failedNotice), findsOneWidget);
  });

  testWidgets('화풍은 페이지마다 따로 바꾸고, 장면과 글은 그대로다', (tester) async {
    // 책이 한 화면에 다 보이도록 세로를 넉넉하게 둔다.
    tester.view.physicalSize = const Size(1100, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final before = library.records.first.page;
    await openBooks(tester);
    // 책을 열면 첫 페이지가 펼쳐진다.
    await openBook(tester, '다이어리');
    expect(find.bySemanticsLabel(RegExp('털실 그림')), findsOneWidget);

    await pressText(tester, '자수');

    final after = library.records.first.page;
    expect(after.style, PictureStyle.cross);
    expect(after.seed, before.seed);
    expect(after.body, before.body);
    expect(library.records.last.page.style, PictureStyle.yarn);
    expect(Library(store).records.first.page.style, PictureStyle.cross);
    expect(find.bySemanticsLabel(RegExp('자수 그림')), findsOneWidget);
    expect(ai.sceneRequests, isEmpty);
  });

  testWidgets('고친 글이 다이어리에 반영되고 그림은 그대로다', (tester) async {
    await showSummaries();
    final seed = library.records.first.page.seed;
    await openBooks(tester);
    await openBook(tester, '다이어리');

    await edit(tester, title: '라떼 사건');

    expect(find.text(editedNotice), findsOneWidget);
    expect(find.text('라떼 사건'), findsOneWidget);
    expect(library.records.first.page.seed, seed);
    expect(ai.sceneRequests, isEmpty);

    expect(Library(store).records.first.page.title, '라떼 사건');
  });

  testWidgets('그림 다시 만들기는 꾸미기 패널을 열고, 실패하거나 취소하면 그림이 그대로다', (tester) async {
    final first = library.records.first;
    await openBooks(tester);
    await openBook(tester, '다이어리');

    await pressText(tester, DiaryBookScreen.redrawLabel);
    expect(find.text(DecorPanel.title), findsOneWidget);
    await pressText(tester, '밤하늘');
    await pressText(tester, DecorPanel.drawLabel);
    expect(ai.decorRequests.single!.place, 'night_sky');
    ai.failScene('그림을 만들지 못했어요.');
    await settle(tester);
    await pressText(tester, DecorPanel.cancelLabel);

    expect(find.text(DecorPanel.title), findsNothing);
    expect(library.records.first.page.seed, first.page.seed);
    expect(
      library.records.first.page.scene.background,
      first.page.scene.background,
    );
    expect(find.text(redrawnNotice), findsNothing);
  });

  testWidgets('글이 많이 바뀌면 묻고, 고른 때에만 그림을 만든다', (tester) async {
    await showSummaries();
    final seed = library.records.first.page.seed;
    await openBooks(tester);
    await openBook(tester, '다이어리');

    await edit(tester, body: '비 오는 길에서 낯선 사람이 우산을 씌워 주었다.');
    expect(find.textContaining('그림도 새 글에 맞춰'), findsOneWidget);
    expect(ai.sceneRequests, isEmpty);

    await pressText(tester, '다시 만들기');
    await pressText(tester, DecorPanel.drawLabel);
    ai.scene();
    await settle(tester);
    // 미리보기 없이 바로 새 그림으로 바뀐다.
    expect(find.text(DecorPanel.title), findsNothing);

    expect(ai.sceneRequests.single.body, startsWith('비 오는 길'));
    expect(library.records.first.page.seed, seed + 1);
    expect(library.records.first.page.scene.weather, 'rain');
  });

  testWidgets('글 수정은 보이는 글 전체를 한 칸에서 고치고, 덧붙이는 칸은 없다', (tester) async {
    await library.save(
      library.records.first.copyWith(additions: ['저녁에 하나 더.']),
    );
    await openBooks(tester);
    await openBook(tester, '다이어리');

    await press(tester, DiaryBookScreen.editLabel);
    // 제목과 본문 두 칸뿐이다.
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('기록에 덧붙일 내용'), findsNothing);
    final body = tester.widget<TextField>(find.byType(TextField).at(1));
    expect(body.controller!.text, '카페에 갔어요\n저녁에 하나 더.');

    await tester.enterText(find.byType(TextField).at(1), '카페에 갔다가 비를 만났어요.');
    await press(tester, EditPageScreen.saveLabel);

    final saved = Library(store).records.first;
    expect(saved.originalText, '카페에 갔다가 비를 만났어요.');
    expect(saved.additions, isEmpty);
    // 대화는 그대로 남는다.
    expect(saved.conversation.single.text, '카페에 갔어요');
    expect(find.bySemanticsLabel('카페에 갔다가 비를 만났어요.'), findsOneWidget);
    // 정리글은 원문을 고쳐도 그대로다.
    expect(saved.page.body, library.records.first.page.body);
  });

  testWidgets('수정을 취소하면 저장된 글이 남는다', (tester) async {
    await showSummaries();
    await openBooks(tester);
    await openBook(tester, '다이어리');

    await press(tester, DiaryBookScreen.editLabel);
    await tester.enterText(find.byType(TextField).first, '버릴 제목');
    await press(tester, EditPageScreen.cancelLabel);
    await tester.tap(find.text('버리기'));
    await settle(tester);

    expect(find.text('쏟아진 라떼'), findsOneWidget);
    expect(library.records.first.page.title, '쏟아진 라떼');
  });

  testWidgets('페이지를 지우면 다이어리에서 사라진다', (tester) async {
    await openBooks(tester);
    await openBook(tester, '다이어리');

    await press(tester, DiaryBookScreen.deleteLabel);
    await tester.tap(find.text('삭제'));
    await settle(tester);

    expect(library.records.single.page.title, '작은 선물');
    await tester.tap(find.byTooltip('다이어리로'));
    await settle(tester);
    expect(find.textContaining('1쪽'), findsOneWidget);
  });

  testWidgets('다이어리의 글자는 에이투지체다', (tester) async {
    Set<String?> fonts(Type screen) => {
      for (final text in tester.widgetList<RichText>(
        find.descendant(
          of: find.byType(screen),
          matching: find.byType(RichText),
        ),
      ))
        text.text.style?.fontFamily,
    }..remove('MaterialIcons');

    await openBooks(tester);
    await openBook(tester, '다이어리');
    expect(fonts(DiaryBookScreen), {NCFonts.chat});
  });

  testWidgets('모든 기록을 지울 수 있다', (tester) async {
    await openBooks(tester);
    await tester.tap(find.byTooltip(DiarySettingsScreen.title));
    await settle(tester);
    // 저장·전송 안내는 ? 버튼을 눌러 GIF 로 본다. 화면 읽기 프로그램은 글로 읽는다.
    expect(find.text(DiarySettingsScreen.storageNote), findsNothing);
    final help = find.byKey(const ValueKey('help-storage.gif'));
    await tester.ensureVisible(help);
    await tester.tap(help);
    await settle(tester);
    expect(
      find.bySemanticsLabel(
        RegExp(RegExp.escape(DiarySettingsScreen.storageNote)),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Cloudflare Workers AI 무료 플랜')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('닫기'));
    await settle(tester);

    // 확인 창에서 취소하면 아무것도 지우지 않는다.
    await press(tester, DiarySettingsScreen.deleteAllLabel);
    await tester.tap(find.text('취소'));
    await settle(tester);
    expect(Library(store).records, isNotEmpty);

    await press(tester, DiarySettingsScreen.deleteAllLabel);
    expect(find.text(DiarySettingsScreen.deleteAllQuestion), findsOneWidget);
    await tester.tap(find.text(DiarySettingsScreen.deleteAllAction));
    await settle(tester);
    expect(Library(store).records, isEmpty);

    await tester.tap(find.byTooltip('다이어리로'));
    await settle(tester);
    expect(find.textContaining('0쪽'), findsOneWidget);
  });

  testWidgets('좁은 화면에서도 책이 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openBooks(tester);
    await openBook(tester, '다이어리');

    expect(tester.takeException(), isNull);
  });

  test('글의 변화 정도를 가린다', () {
    expect(changedALot('친구와 카페에 갔다.', '친구와 카페에 갔다!'), isFalse);
    expect(changedALot('친구와 카페에 갔다.', '혼자 바다를 보며 걸었다.'), isTrue);
  });
}
