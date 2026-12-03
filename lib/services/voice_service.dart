import 'voice_stub.dart' if (dart.library.js_interop) 'voice_web.dart';

/// 음성 입력 중 생긴 문제. 화면은 이 값을 보고 글쓰기로 돌아간다.
enum VoiceError {
  /// 이 브라우저에는 음성 인식이 없다.
  unsupported,

  /// 마이크 권한을 받지 못했다.
  denied,

  /// 아무 말도 듣지 못했다.
  noSpeech,

  /// 네트워크 등 그 밖의 문제.
  failed,
}

/// 말하면 글자로 바꾸고(받아쓰기), 글을 소리 내어 읽는다(읽어 주기).
///
/// 브라우저가 가진 기능만 쓴다. 받아쓰기는 브라우저마다 소리를 처리하는 곳이 다르다
/// (Chrome 은 Google 서버로 보낸다). 앱 서버로는 소리를 보내지 않는다.
abstract class VoiceService {
  /// 지금 플랫폼에 맞는 구현. 웹이 아니면 아무 기능도 없는 구현이다.
  factory VoiceService.platform() => createPlatformVoice();

  bool get canListen;
  bool get canSpeak;

  /// 받아쓰기를 시작한다. [onText] 는 듣는 동안 지금까지의 글을 계속 넘기고,
  /// 끝나면 [onDone] 이 마지막 글(없으면 빈 글)과 함께 한 번 불린다.
  void listen({
    required void Function(String text) onText,
    required void Function(String text, VoiceError? error) onDone,
  });

  /// 받아쓰기를 멈춘다. 들은 데까지는 [listen] 의 onDone 으로 넘어온다.
  void stopListening();

  /// 글을 한국어로 읽어 준다. 읽던 것이 있으면 멈추고 새로 읽는다.
  void speak(String text);

  void stopSpeaking();
}
