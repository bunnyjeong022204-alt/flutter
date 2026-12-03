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

  // 화면에서 쓰는 파생 색
  static const backdrop = Color(0xFFEEEAE4);
  static const cream = Color(0xFFF5F0E5);
  static const botEdge = Color(0xFFD7D0C2);
  static const botInk = Color(0xFF433C36);
  static const userPaper = Color(0xFFF0DFE5);
  static const mutedInk = Color(0xFF6F655E);

  /// 종이·책 화면의 제목과 본문 글자(디자인 시스템 text.body).
  /// 여러 곳에 직접 적혀 있던 값에 이름만 붙였다.
  static const bookInk = Color(0xFF3C3035);

  /// 이끼 초록. 대화창 입력 도구와 떠오르는 말에 쓰던 값에 이름만 붙였다.
  /// 디자인 시스템의 성공 상태(status.ok) 후보.
  static const moss = Color(0xFF55603F);

  // 상태 색. 버건디(주요 행동)와 헷갈리지 않게 따로 둔다. 디자인 시스템 §1.3.
  /// 오류·위험(삭제, 버리기, 실패 안내). 벽돌색.
  static const danger = Color(0xFFA33A2C);
  static const dangerSoft = Color(0xFFF6D9D2);

  /// 경고·주의(임시 응답 안내 등). 황토색.
  static const warning = Color(0xFF85570F);
  static const warningSoft = Color(0xFFF6E6BF);
}
