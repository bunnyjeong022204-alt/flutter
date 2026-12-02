import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/app/app.dart';
import 'package:night_call/features/books/book_viewer.dart';
import 'package:night_call/features/books/diary_book_screen.dart';
import 'package:night_call/features/books/edit_page_screen.dart';
import 'package:night_call/features/books/my_books_screen.dart';
import 'package:night_call/features/books/page_actions.dart';
import 'package:night_call/features/books/picture_book_screen.dart';
import 'package:night_call/features/intro/intro_screen.dart';
import 'package:night_call/services/library.dart';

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

  Future<void> openBooks(WidgetTester tester) async {
    await tester.pumpWidget(
      NightCallApp(aiService: ai, library: library, soundPlayer: FakeSound()),
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(IntroScreen.booksLabel));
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
      await tester.enterText(find.byType(TextField).last, body);
    }
    await press(tester, EditPageScreen.saveLabel);
  }

  testWidgets('일기책은 표지 다음에 날짜순으로 넘긴다', (tester) async {
    await openBooks(tester);
    expect(find.textContaining('2쪽'), findsNWidgets(2));
    await openBook(tester, '일기책');
    expect(find.text('쏟아진 라떼'), findsOneWidget);
    expect(find.text('2026년 12월 1일 화요일'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);

    await next(tester);
    expect(find.text('작은 선물'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('그림책에서 글을 숨겼다 다시 보고, 설정을 기억한다', (tester) async {
    await openBooks(tester);
    await openBook(tester, '나의 그림책');
    expect(find.text('친구와 카페에서 한참 웃었다.'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(find.text('쏟아진 라떼'), findsNothing);
    expect(find.text('친구와 카페에서 한참 웃었다.'), findsNothing);
    expect(find.text(PictureBookScreen.editLabel), findsNothing);
    expect(find.bySemanticsLabel('실뜨기 그림'), findsOneWidget);
    // 숨겨도 글은 남는다.
    expect(library.records.first.page.body, '친구와 카페에서 한참 웃었다.');
    expect(Library(store).showText, isFalse);

    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(find.text('친구와 카페에서 한참 웃었다.'), findsOneWidget);
  });

  testWidgets('그림책에서 고친 글이 일기책에 반영되고 그림은 그대로다', (tester) async {
    final seed = library.records.first.page.seed;
    await openBooks(tester);
    await openBook(tester, '나의 그림책');

    await edit(tester, title: '라떼 사건');

    expect(find.text(editedNotice), findsOneWidget);
    expect(find.text('라떼 사건'), findsOneWidget);
    expect(library.records.first.page.seed, seed);
    expect(ai.sceneRequests, isEmpty);

    await tester.tap(find.byTooltip('내 책으로'));
    await settle(tester);
    await openBook(tester, '일기책');
    expect(find.text('라떼 사건'), findsOneWidget);
    expect(Library(store).records.first.page.title, '라떼 사건');
  });

  testWidgets('글이 많이 바뀌면 묻고, 고른 때에만 그림을 만든다', (tester) async {
    final seed = library.records.first.page.seed;
    await openBooks(tester);
    await openBook(tester, '나의 그림책');

    await edit(tester, body: '비 오는 길에서 낯선 사람이 우산을 씌워 주었다.');
    expect(find.textContaining('그림도 새 글에 맞춰'), findsOneWidget);
    expect(ai.sceneRequests, isEmpty);

    await tester.tap(find.text('다시 만들기'));
    await settle(tester);
    ai.scene();
    await settle(tester);

    expect(ai.sceneRequests.single.body, startsWith('비 오는 길'));
    expect(library.records.first.page.seed, seed + 1);
    expect(library.records.first.page.scene.weather, 'rain');
  });

  testWidgets('수정을 취소하면 저장된 글이 남는다', (tester) async {
    await openBooks(tester);
    await openBook(tester, '일기책');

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
    await openBook(tester, '일기책');

    await press(tester, DiaryBookScreen.deleteLabel);
    await tester.tap(find.text('삭제'));
    await settle(tester);

    expect(library.records.single.page.title, '작은 선물');
    await tester.tap(find.byTooltip('내 책으로'));
    await settle(tester);
    expect(find.textContaining('1쪽'), findsNWidgets(2));
  });

  testWidgets('모든 기록을 지울 수 있다', (tester) async {
    await openBooks(tester);
    await press(tester, MyBooksScreen.deleteAllLabel);
    await tester.tap(find.text('모두 삭제'));
    await settle(tester);

    expect(Library(store).records, isEmpty);
    expect(find.textContaining('0쪽'), findsNWidgets(2));
  });

  testWidgets('좁은 화면에서도 책이 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openBooks(tester);
    await openBook(tester, '나의 그림책');

    expect(tester.takeException(), isNull);
  });

  test('글의 변화 정도를 가린다', () {
    expect(changedALot('친구와 카페에 갔다.', '친구와 카페에 갔다!'), isFalse);
    expect(changedALot('친구와 카페에 갔다.', '혼자 바다를 보며 걸었다.'), isTrue);
  });
}
