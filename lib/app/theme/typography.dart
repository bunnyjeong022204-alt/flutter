import 'package:material_ui/material_ui.dart';

import 'colors.dart';

/// 글꼴은 두 가지만 쓴다.
abstract final class NCFonts {
  /// 에이투지체. 통화 화면의 모든 글자에 쓴다.
  static const chat = 'A2Z';

  /// 느좋체. 통화 화면 밖(미리보기, 책 등)에 쓴다. ThemeData 기본 글꼴이다.
  static const ui = 'Neujot';
}

/// 통화 화면의 글자 모양.
abstract final class NCText {
  static const message = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 17,
    height: 1.62,
    color: NCColors.botInk,
  );

  static const input = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 16,
    color: NCColors.cocoaBrown,
  );

  static const dateStamp = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 11,
    letterSpacing: 1,
    color: NCColors.mutedInk,
  );

  static const timer = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.4,
    fontFeatures: [FontFeature.tabularFigures()],
    color: NCColors.cocoaBrown,
  );

  static const callState = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 13,
    color: NCColors.mutedInk,
  );

  static const button = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 14,
    color: NCColors.pureWhite,
  );

  static const note = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 12,
    color: NCColors.mutedInk,
  );
}
