import 'package:material_ui/material_ui.dart';

/// 색상 토큰. 값은 웹 시안(backend/web/index.html)에서 가져왔다.
abstract final class NCColors {
  // 개발 계획서의 기본 토큰
  static const paperMint = Color(0xFFDCE8E5);
  static const lilac = Color(0xFFC5B7C0);
  static const rosePink = Color(0xFFE9BDD0);
  static const cherryBurgundy = Color(0xFF76283E);
  static const chromeSilver = Color(0xFFC8C8C1);
  static const cocoaBrown = Color(0xFF594B45);
  static const inkBlack = Color(0xFF171514);
  static const pureWhite = Color(0xFFFFFFFF);

  // 채팅 화면에 쓰는 파생 색
  static const backdrop = Color(0xFFEEEAE4);
  static const cream = Color(0xFFF5F0E5);
  static const botPaper = Color(0xFFF4F0E6);
  static const botEdge = Color(0xFFD7D0C2);
  static const botStripe = Color(0xFFA5B4AA);
  static const botInk = Color(0xFF433C36);
  static const userPaper = Color(0xFFF0DFE5);
  static const userEdge = Color(0xFFD8BCC8);
  static const userStripe = Color(0xFFCB91A8);
  static const rule = Color(0xFFA8B8B1);
  static const mutedInk = Color(0xFF6F655E);
  static const warnInk = Color(0xFF9A3B4C);
}
