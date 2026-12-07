import 'analytics_stub.dart' if (dart.library.js_interop) 'analytics_web.dart';

/// 웹에서 Google Tag Manager 의 `dataLayer` 로 사용 이벤트를 보낸다.
/// 앱(안드로이드·iOS)과 시험에서는 아무것도 하지 않는다.
///
/// 이벤트 이름과 화면 이름만 보낸다. 일기·대화 글, 이름, 사진, 날짜는 절대 넣지 않는다.
abstract final class Analytics {
  /// 시험에서는 가짜로 바꿀 수 있다.
  static void Function(String event, Map<String, String> params) push =
      pushWithPlatform;

  /// 대문을 열고 대화창에 들어갔다.
  static void gateOpen() => push('gate_open', const {});

  /// 메시지를 보내고 답을 받았다. 글은 보내지 않는다.
  static void messageSent() => push('message_sent', const {});

  /// 오늘의 페이지를 다이어리에 저장했다.
  static void pageCreated() => push('page_created', const {});

  /// 그림 테마를 적용했다.
  static void themeApplied() => push('theme_applied', const {});

  /// 화면이 바뀌었다. [screen] 은 아래 이름 가운데 하나.
  static void screenView(String screen) =>
      push('screen_view', {'screen_name': screen});

  static const gate = 'gate';
  static const call = 'call';
  static const todayPage = 'today_page';
  static const diary = 'diary';
  static const settings = 'settings';
}
