import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/features/decorate/decor_panel.dart';
import 'package:night_call/app/app.dart';
import 'package:night_call/app/theme/typography.dart';
import 'package:night_call/features/books/book_viewer.dart';
import 'package:night_call/features/books/diary_book_screen.dart';
import 'package:night_call/features/books/diary_settings_screen.dart';
import 'package:night_call/features/books/edit_page_screen.dart';
import 'package:night_call/features/books/my_books_screen.dart';
import 'package:night_call/features/books/page_actions.dart';
import 'package:night_call/features/books/picture_book_screen.dart';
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

  // 일지는 기본으로 내 원문을 보여 준다. 제목으로 쪽을 찾는 시험은 AI 정리글 보기로 바꾼다.
  Future<void> showSummaries() => library.saveSettings(
    journalLabel: '',
    pictureLabel: '',
    journalShowsOriginal: false,
  );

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
    await press(tester, PictureBookScreen.editLabel);
    if (title != null) {
      await tester.enterText(find.byType(TextField).first, title);
    }
    if (body != null) {
      await tester.enterText(find.byType(TextField).at(1), body);
    }
    await press(tester, EditPageScreen.saveLabel);
  }

  testWidgets('두 권은 서로 다른 실물 다이어리 사진 표지이고, 제목 줄이 맞는다', (tester) async {
    await openBooks(tester);
    final photos = {
      for (final image in tester.widgetList<Image>(find.byType(Image)))
        if (image.image case AssetImage(:final assetName)
            when assetName.startsWith('assets/books/'))
          assetName,
    };
    expect(photos, {
      'assets/books/diary_leather.webp',
      'assets/books/diary_heart_lock.webp',
    });
    final diary = tester.getCenter(find.text('일지'));
    final pictures = tester.getCenter(find.text('그림'));
    expect(diary.dy, pictures.dy);
    // 두 칸의 가운데선이 화면 가운데를 사이에 두고 같은 거리에 있다.
    final middle = tester.getSize(find.byType(MaterialApp)).width / 2;
    expect((middle - diary.dx - (pictures.dx - middle)).abs(), lessThan(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('표지를 연달아 눌러도 책은 한 번만 펼쳐진다', (tester) async {
    await openBooks(tester);
    final cover = find.bySemanticsLabel(RegExp('일지 펼쳐보기'));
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
    await openBook(tester, '일지');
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
    await openBook(tester, '일지');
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

  testWidgets('일지는 기본으로 내 원문을 날짜순으로 보여 준다', (tester) async {
    await openBooks(tester);
    expect(find.textContaining('2쪽'), findsNWidgets(2));
    await openBook(tester, '일지');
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
    await openBook(tester, '일지');
    expect(find.text('쏟아진 라떼'), findsOneWidget);
    await next(tester);
    expect(find.text('작은 선물'), findsOneWidget);
  });

  testWidgets('그림책에서 글을 숨겼다 다시 보고, 설정을 기억한다', (tester) async {
    await openBooks(tester);
    await openBook(tester, '그림');
    expect(find.text('친구와 카페에서 한참 웃었다.'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(find.text('쏟아진 라떼'), findsNothing);
    expect(find.text('친구와 카페에서 한참 웃었다.'), findsNothing);
    expect(find.text(PictureBookScreen.editLabel), findsNothing);
    expect(find.bySemanticsLabel('털실 그림'), findsOneWidget);
    // 숨겨도 글은 남는다.
    expect(library.records.first.page.body, '친구와 카페에서 한참 웃었다.');
    expect(Library(store).showTextFor(library.records.first.id), isFalse);
    // 다른 페이지의 글은 그대로 보인다.
    expect(Library(store).showTextFor(library.records.last.id), isTrue);

    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(find.text('친구와 카페에서 한참 웃었다.'), findsOneWidget);
  });

  testWidgets('그림 화면에서 지금 그림을 PNG 원본 크기로 내려받고, 실패하면 알린다', (tester) async {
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
    await openBook(tester, '그림');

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
        final button = tester.widget<TextButton>(
          find.ancestor(
            of: find.text(PictureDownloadButton.label),
            matching: find.byWidgetPredicate((w) => w is TextButton),
          ),
        );
        if (button.onPressed != null) break;
      }
      await settle(tester);
    }

    await download();
    final (bytes, name, type) = saved.single;
    expect(name, '일필로_그림_2026-12-01.png');
    expect(type, 'image/png');
    // PNG 머리글
    expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
    // 가로 1200, 세로 800(IHDR) — 그림의 원래 크기
    int word(int at) =>
        (bytes[at] << 24) |
        (bytes[at + 1] << 16) |
        (bytes[at + 2] << 8) |
        bytes[at + 3];
    expect((word(16), word(20)), (1200, 800));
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
    await openBook(tester, '그림');
    expect(find.bySemanticsLabel(RegExp('털실 그림')), findsOneWidget);

    await tester.tap(find.text('자수'));
    await settle(tester);

    final after = library.records.first.page;
    expect(after.style, PictureStyle.cross);
    expect(after.seed, before.seed);
    expect(after.body, before.body);
    expect(library.records.last.page.style, PictureStyle.yarn);
    expect(Library(store).records.first.page.style, PictureStyle.cross);
    expect(find.bySemanticsLabel(RegExp('자수 그림')), findsOneWidget);
    expect(ai.sceneRequests, isEmpty);
  });

  testWidgets('그림책에서 고친 글이 일기책에 반영되고 그림은 그대로다', (tester) async {
    await showSummaries();
    final seed = library.records.first.page.seed;
    await openBooks(tester);
    await openBook(tester, '그림');

    await edit(tester, title: '라떼 사건');

    expect(find.text(editedNotice), findsOneWidget);
    expect(find.text('라떼 사건'), findsOneWidget);
    expect(library.records.first.page.seed, seed);
    expect(ai.sceneRequests, isEmpty);

    await tester.tap(find.byTooltip('다이어리로'));
    await settle(tester);
    await openBook(tester, '일지');
    expect(find.text('라떼 사건'), findsOneWidget);
    expect(Library(store).records.first.page.title, '라떼 사건');
  });

  testWidgets('그림 다시 만들기는 꾸미기 패널을 열고, 실패하거나 취소하면 그림이 그대로다', (tester) async {
    final first = library.records.first;
    await library.setShowText(first.id, true);
    await openBooks(tester);
    await openBook(tester, '그림');

    await pressText(tester, PictureBookScreen.redrawLabel);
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
    final seed = library.records.first.page.seed;
    await openBooks(tester);
    await openBook(tester, '그림');

    await edit(tester, body: '비 오는 길에서 낯선 사람이 우산을 씌워 주었다.');
    expect(find.textContaining('그림도 새 글에 맞춰'), findsOneWidget);
    expect(ai.sceneRequests, isEmpty);

    await pressText(tester, '다시 만들기');
    await pressText(tester, DecorPanel.drawLabel);
    ai.scene();
    await settle(tester);
    expect(library.records.first.page.seed, seed);
    await pressText(tester, DecorPanel.applyLabel);

    expect(ai.sceneRequests.single.body, startsWith('비 오는 길'));
    expect(library.records.first.page.seed, seed + 1);
    expect(library.records.first.page.scene.weather, 'rain');
  });

  testWidgets('수정을 취소하면 저장된 글이 남는다', (tester) async {
    await showSummaries();
    await openBooks(tester);
    await openBook(tester, '일지');

    await press(tester, DiaryBookScreen.editLabel);
    await tester.enterText(find.byType(TextField).first, '버릴 제목');
    await press(tester, EditPageScreen.cancelLabel);
    await tester.tap(find.text('버리기'));
    await settle(tester);

    expect(find.text('쏟아진 라떼'), findsOneWidget);
    expect(library.records.first.page.title, '쏟아진 라떼');
  });

  testWidgets('페이지를 지우면 두 책에서 사라진다', (tester) async {
    await openBooks(tester);
    await openBook(tester, '일지');

    await press(tester, DiaryBookScreen.deleteLabel);
    await tester.tap(find.text('삭제'));
    await settle(tester);

    expect(library.records.single.page.title, '작은 선물');
    await tester.tap(find.byTooltip('다이어리로'));
    await settle(tester);
    expect(find.textContaining('1쪽'), findsNWidgets(2));
  });

  testWidgets('일지와 그림의 글자는 에이투지체다', (tester) async {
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
    await openBook(tester, '일지');
    expect(fonts(DiaryBookScreen), {NCFonts.chat});
    await tester.tap(find.byTooltip('다이어리로'));
    await settle(tester);

    await openBook(tester, '그림');
    expect(fonts(PictureBookScreen), {NCFonts.chat});
  });

  testWidgets('모든 기록을 지울 수 있다', (tester) async {
    await openBooks(tester);
    await tester.tap(find.byTooltip(DiarySettingsScreen.title));
    await settle(tester);
    expect(find.text(DiarySettingsScreen.storageNote), findsOneWidget);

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
    expect(find.textContaining('0쪽'), findsNWidgets(2));
  });

  testWidgets('좁은 화면에서도 책이 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openBooks(tester);
    await openBook(tester, '그림');

    expect(tester.takeException(), isNull);
  });

  test('글의 변화 정도를 가린다', () {
    expect(changedALot('친구와 카페에 갔다.', '친구와 카페에 갔다!'), isFalse);
    expect(changedALot('친구와 카페에 갔다.', '혼자 바다를 보며 걸었다.'), isTrue);
  });
}
