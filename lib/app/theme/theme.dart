import 'package:flutter/material.dart';

import 'colors.dart';
import 'typography.dart';

export 'colors.dart';
export 'motion.dart';
export 'spacing.dart';
export 'textures.dart';
export 'typography.dart';

/// 앱 전체 테마. 기본 글꼴은 느좋체, 대화 채팅만 [NCTypography.chatBot] 등으로 에이투지체를 쓴다.
ThemeData buildNightCallTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: NCFonts.ui,
    scaffoldBackgroundColor: NCColors.pureWhite,
    colorScheme: ColorScheme.fromSeed(
      seedColor: NCColors.cherryBurgundy,
      primary: NCColors.cherryBurgundy,
      surface: NCColors.cream,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: NCFonts.ui,
      bodyColor: NCColors.cocoaBrown,
      displayColor: NCColors.inkBlack,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: NCColors.cherryBurgundy,
      selectionColor: NCColors.rosePink,
    ),
  );
}
