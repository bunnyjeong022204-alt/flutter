// 이 파일은 tool/gen_colors.dart 가 docs/design_tokens.json 으로 만든다. 직접 고치지 마세요.
// 색을 바꾸려면 JSON 을 고친 뒤 `dart run tool/gen_colors.dart` 를 실행해요.
import 'package:material_ui/material_ui.dart';

/// 색상 토큰. 기준은 docs/design_tokens.json 의 `color`.
abstract final class NCColors {
  /// 정원·오프닝 바탕(bg.garden).
  static const paperMint = Color(0xFFDCE8E5);

  /// 차분한 강조(accent.calm).
  static const lilac = Color(0xFFC5B7C0);

  /// 부드러운 강조(accent.soft).
  static const rosePink = Color(0xFFE9BDD0);

  /// 주요 행동 한 가지(action.primary). 화면의 3% 안에서만 쓴다.
  static const cherryBurgundy = Color(0xFF76283E);

  /// 금속 테두리, 꺼진 상태.
  static const chromeSilver = Color(0xFFC8C8C1);

  /// 단추 글자와 진한 테두리.
  static const cocoaBrown = Color(0xFF594B45);

  /// 가장 진한 글자(text.strong).
  static const inkBlack = Color(0xFF171514);

  /// 앱 바탕(bg.canvas).
  static const backdrop = Color(0xFFEEEAE4);

  /// 종이 면(surface.paper).
  static const cream = Color(0xFFF5F0E5);

  /// 떠 있는 면과 주요 행동 위 글자.
  static const pureWhite = Color(0xFFFFFFFF);

  /// 종이·책 화면의 제목과 본문 글자(text.body).
  static const bookInk = Color(0xFF3C3035);

  /// 대화창 AI 말 글자(text.chat).
  static const botInk = Color(0xFF433C36);

  /// 흐린 글자(text.muted).
  static const mutedInk = Color(0xFF6F655E);

  /// 종이 테두리(border.paper).
  static const botEdge = Color(0xFFD7D0C2);

  /// 사용자 말 종이(surface.user).
  static const userPaper = Color(0xFFF0DFE5);

  /// 이끼 초록. 입력 도구, 떠오르는 말, 성공 상태(status.ok).
  static const moss = Color(0xFF55603F);

  /// 오류·위험(삭제, 버리기, 실패 안내). 벽돌색. 버건디와 헷갈리지 않게 따로 둔다.
  static const danger = Color(0xFFA33A2C);

  /// 오류 안내 바탕.
  static const dangerSoft = Color(0xFFF6D9D2);

  /// 경고·주의(임시 응답 안내 등). 황토색.
  static const warning = Color(0xFF85570F);

  /// 경고 안내 바탕.
  static const warningSoft = Color(0xFFF6E6BF);
}
