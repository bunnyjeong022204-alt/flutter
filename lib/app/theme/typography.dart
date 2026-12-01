import 'dart:ui' show FontFeature;

import 'package:flutter/painting.dart';

import 'colors.dart';

/// 폰트 규칙
/// - 대화 채팅(메시지 쪽지, 입력창, 대화 속 날짜) → 에이투지체 [NCFonts.chat]
/// - 그 외 모든 UI(헤더, 타이머, 버튼, 안내 문구, 기록 카드) → 느좋체 [NCFonts.ui]
/// 다른 폰트로 몰래 바꾸지 않는다.
abstract final class NCFonts {
  static const ui = 'Neujot';
  static const chat = 'A2Z';
}

abstract final class NCTypography {
  // ── 느좋체 (UI) ──
  static const display = TextStyle(
    fontFamily: NCFonts.ui,
    fontSize: 29,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: Color(0xFF3C3035),
  );

  static const title = TextStyle(
    fontFamily: NCFonts.ui,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: NCColors.inkBlack,
  );

  static const body = TextStyle(
    fontFamily: NCFonts.ui,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.8,
    color: Color(0xFF4E4145),
  );

  /// 대문자 라벨 (CALL ARCHIVE / 001 같은 것). 대문자 변환은 위젯에서.
  static const label = TextStyle(
    fontFamily: NCFonts.ui,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    letterSpacing: 1.8,
    height: 1.2,
    color: Color(0xFF554B4D),
  );

  /// 통화 타이머 00:03:21 — 숫자 폭 고정
  static const timer = TextStyle(
    fontFamily: NCFonts.ui,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.4,
    color: NCColors.cocoaBrown,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const callState = TextStyle(
    fontFamily: NCFonts.ui,
    fontSize: 12,
    color: Color(0xFF887A72),
  );

  static const button = TextStyle(
    fontFamily: NCFonts.ui,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: NCColors.pureWhite,
  );

  /// 입력창 아래 안내 문구
  static const caption = TextStyle(
    fontFamily: NCFonts.ui,
    fontSize: 11,
    height: 1.4,
    color: NCColors.textMuted,
  );

  static const toast = TextStyle(
    fontFamily: NCFonts.ui,
    fontSize: 12,
    color: NCColors.pureWhite,
  );

  // ── 에이투지체 (대화 채팅) ──
  static const chatBot = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 1.62,
    color: NCColors.inkSoft,
  );

  static const chatUser = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 1.62,
    color: NCColors.cocoaBrown,
  );

  static const chatInput = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: Color(0xFF4C403B),
  );

  static const chatHint = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: NCColors.textHint,
  );

  static const chatDate = TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 11,
    letterSpacing: 1,
    color: NCColors.textDate,
  );
}
