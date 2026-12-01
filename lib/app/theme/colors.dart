import 'package:flutter/painting.dart';

/// Night Call 색상 토큰.
///
/// 레퍼런스(민트 종이, 라일락 인덱스 카드, 로즈 블러 텍스트, 버건디 클립,
/// 크롬 다이얼, 코코아 인쇄 잉크)에서 뽑은 팔레트. 값은 현재 웹 미리보기와 같다.
abstract final class NCColors {
  // ── 기본 팔레트 ──
  static const paperMint = Color(0xFFDCE8E5);
  static const paperMintDeep = Color(0xFFBBCFCF);
  static const lilac = Color(0xFFC5B7C0);
  static const lilacDeep = Color(0xFFAEA0A7);
  static const rosePink = Color(0xFFE9BDD0);
  static const rosePinkLight = Color(0xFFF6E4EC);
  static const cherryBurgundy = Color(0xFF76283E);
  static const chromeSilver = Color(0xFFC8C8C1);
  static const chromeHighlight = Color(0xFFE8E8E0);
  static const cocoaBrown = Color(0xFF594B45);
  static const inkBlack = Color(0xFF171514);
  static const cream = Color(0xFFF5F0E5);
  static const pureWhite = Color(0xFFFFFFFF);

  // ── 종이 쪽지 ──
  /// 봇 메시지 쪽지 (따뜻한 미색 종이)
  static const slipPaper = Color(0xFFF4F0E6);
  static const slipBorder = Color(0xFFD7D0C2);
  static const slipEdge = Color(0xFFA5B4AA);

  /// 사용자 메시지 쪽지 (연분홍 메모지)
  static const memoPaper = Color(0xFFF0DFE5);
  static const memoBorder = Color(0xFFD8BCC8);
  static const memoEdge = Color(0xFFCB91A8);

  // ── 글자 ──
  static const inkSoft = Color(0xFF433C36);
  static const textMuted = Color(0xFF8D8178);
  static const textHint = Color(0xFFA79B8C);
  static const textDate = Color(0xFF777E75);

  // ── 선·상태 ──
  static const hairline = Color(0xFF879B97);
  static const buttonBorder = Color(0xFFB9C6C0);
  static const warning = Color(0xFF9A3B4C);
  static const toast = Color(0xFF382D2C);

  // ── 그림자 (반투명) ──
  static const shadowSoft = Color(0x194A463E);
  static const shadowContact = Color(0x2042372E);
}
