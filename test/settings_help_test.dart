import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_call/features/books/diary_settings_screen.dart';
import 'package:night_call/services/library.dart';

void main() {
  const helps = [
    DiarySettingsScreen.soundHelp,
    DiarySettingsScreen.voiceHelp,
    DiarySettingsScreen.diaryHelp,
    DiarySettingsScreen.gateHelp,
    DiarySettingsScreen.textViewHelp,
    DiarySettingsScreen.chapterHelp,
    DiarySettingsScreen.todayPictureHelp,
    DiarySettingsScreen.lookHelp,
    DiarySettingsScreen.storageHelp,
  ];

  test('설명 GIF 는 모두 있고 GIF 파일이다', () {
    for (final help in helps) {
      final file = File(help.asset);
      expect(file.existsSync(), isTrue, reason: help.asset);
      final head = file.readAsBytesSync().take(6).toList();
      expect(
        String.fromCharCodes(head),
        startsWith('GIF8'),
        reason: help.asset,
      );
    }
  });

  testWidgets('설정 카드에는 설명 글 대신 ? 버튼이 있고, 누르면 GIF 를 띄운다', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final library = Library(MemoryStore());
    await tester.pumpWidget(
      MaterialApp(home: DiarySettingsScreen(library: library)),
    );
    await tester.pump();

    for (final note in [
      DiarySettingsScreen.diaryPickNote,
      DiarySettingsScreen.gateNote,
      DiarySettingsScreen.todayPictureNote,
      DiarySettingsScreen.lookNote,
      DiarySettingsScreen.photoNote,
      DiarySettingsScreen.storageNote,
      DiarySettingsScreen.sendingNote,
      DiarySettingsScreen.voiceNote,
    ]) {
      expect(find.text(note), findsNothing, reason: note);
    }
    // 효과음 스위치는 sound 를 줄 때만 보인다. 나머지 카드마다 ? 버튼이 하나씩 있다.
    for (final help in helps.where((h) => h != DiarySettingsScreen.soundHelp)) {
      expect(find.byKey(ValueKey('help-${help.gif}')), findsOneWidget);
    }

    await tester.tap(find.byKey(const ValueKey('help-today_picture.gif')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Dialog), findsOneWidget);
    final image = tester.widget<Image>(
      find.descendant(of: find.byType(Dialog), matching: find.byType(Image)),
    );
    expect(
      (image.image as AssetImage).assetName,
      'assets/help/today_picture.gif',
    );
    expect(image.semanticLabel, DiarySettingsScreen.todayPictureNote);

    await tester.tap(find.byTooltip('닫기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Dialog), findsNothing);
  });
}
