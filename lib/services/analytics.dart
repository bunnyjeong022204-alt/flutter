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

  /// 대화에서 기록할 날짜를 바꿨다. [append] 는 이미 기록이 있는 날에 이어 붙이기로 했는지.
  static void dateChanged({required bool append}) =>
      push('date_changed', {'append': '$append'});

  /// 통화를 끊고 오늘의 페이지로 갔다. [messages] 는 사용자가 보낸 말의 수.
  static void callEnded(int messages) =>
      push('call_end', {'messages': '$messages'});

  /// 마이크를 눌러 받아쓰기를 시작했다.
  static void voiceStart() => push('voice_start', const {});

  /// 받아쓴 말을 보냈다. [reason] 은 silence(3초 침묵)·sentences(세 문장)·manual(직접 멈춤).
  static void voiceSent(String reason) =>
      push('voice_sent', {'reason': reason});

  /// 받아쓰기가 오류로 끝났다. [type] 은 unsupported·denied·noSpeech·failed.
  static void voiceError(String type) => push('voice_error', {'type': type});

  /// 답장을 소리로 읽으려 했다. [result] 는 played·failed·unavailable.
  static void voiceReply(String result) =>
      push('voice_reply', {'result': result});

  /// 오늘의 페이지 글과 그림을 만들었다. [mock] 은 임시 응답으로 만들었는지.
  static void pageGenerated({required bool mock}) =>
      push('page_generated', {'mock': '$mock'});

  /// 오늘의 페이지를 만들지 못했다.
  static void pageGenerateFailed() => push('page_generate_failed', const {});

  /// 오늘의 페이지에서 그림을 다시 만들었다.
  static void pictureRedrawn() => push('picture_redrawn', const {});

  /// 오늘의 페이지를 저장하지 않고 버렸다.
  static void pageDiscarded() => push('page_discarded', const {});

  /// 다이어리에서 책을 펼쳤다.
  static void bookOpened() => push('book_opened', const {});

  /// 보관된 대화를 다시 이어 갔다.
  static void draftResumed() => push('draft_resumed', const {});

  /// 다이어리 쪽을 고쳐 저장했다. [part] 는 text(글)·decor(꾸미기).
  static void pageEdited(String part) => push('page_edited', {'part': part});

  /// 다이어리 쪽 하나를 지웠다.
  static void pageDeleted() => push('page_deleted', const {});

  /// 설정에서 기록을 모두 지웠다.
  static void allDeleted() => push('all_deleted', const {});

  /// 화면이 바뀌었다. [screen] 은 아래 이름 가운데 하나.
  static void screenView(String screen) =>
      push('screen_view', {'screen_name': screen});

  static const gate = 'gate';
  static const call = 'call';
  static const todayPage = 'today_page';
  static const diary = 'diary';
  static const settings = 'settings';
}
