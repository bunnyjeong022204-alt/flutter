import 'package:material_ui/material_ui.dart';

import 'colors.dart';

/// 앱 전체가 에이투지체(A2Z) 하나만 쓴다(2026-12-04 사용자 요청). ThemeData 기본 글꼴이다.
abstract final class NCFonts {
  static const chat = 'A2Z';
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

/// 이 아래 화면의 글자를 모두 에이투지체로 바꾼다(다이어리의 일지·그림).
class A2zScope extends StatelessWidget {
  const A2zScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: NCFonts.chat),
        primaryTextTheme: theme.primaryTextTheme.apply(
          fontFamily: NCFonts.chat,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: NCFonts.chat),
        child: child,
      ),
    );
  }
}
