import 'voice_stub.dart'
    if (dart.library.js_interop) 'voice_web.dart'
    if (dart.library.io) 'voice_mobile.dart';

/// 음성 입력 중 생긴 문제. 화면은 이 값을 보고 글쓰기로 돌아간다.
enum VoiceError {
  /// 이 브라우저에서는 기기 안 받아쓰기를 쓸 수 없다.
  unsupported,

  /// 마이크 권한을 받지 못했다.
  denied,

  /// 아무 말도 듣지 못했다.
  noSpeech,

  /// 그 밖의 문제.
  failed,
}

/// 기기 안 받아쓰기(한국어)를 지금 쓸 수 있는지.
enum ListenSupport {
  /// 바로 쓸 수 있다.
  ready,

  /// 브라우저가 한국어 인식 언어팩을 한 번 내려받으면 쓸 수 있다.
  needsDownload,

  /// 언어팩을 받는 중이다.
  downloading,

  /// 이 브라우저는 기기 안 받아쓰기를 지원하지 않는다. 마이크를 끈다.
  unsupported,
}

/// 말하면 글자로 바꾸고(받아쓰기), 글을 소리 내어 읽는다(읽어 주기).
///
/// 둘 다 기기 안에서 처리하는 방식만 쓴다.
/// - 받아쓰기: 브라우저 음성 인식의 기기 내 모드(`processLocally`) 또는 Android on-device recognizer.
///   이 모드를 쓸 수 없으면 클라우드 인식으로 넘기지 않고 마이크를 끈다.
/// - 읽어 주기: Supertonic 3 모델을 이 브라우저 안(onnxruntime-web)에서 돌린다.
///   모델 파일은 이 컴퓨터의 앱 서버에 있으면 거기서, 없으면 Hugging Face 에서 받는다
///   (파일만 받고 읽을 글은 보내지 않는다). 브라우저의 기본 목소리(speechSynthesis)는
///   온라인 목소리를 쓸 수 있어 쓰지 않는다.
abstract class VoiceService {
  /// 지금 플랫폼에 맞는 구현.
  factory VoiceService.platform() => createPlatformVoice();

  /// 기기 안 받아쓰기를 쓸 수 있는지 살핀다.
  Future<ListenSupport> checkListening();

  /// 브라우저가 한국어 인식 언어팩을 내려받게 한다. 사용자가 누른 뒤에만 부른다.
  /// 받은 뒤 쓸 수 있으면 true.
  Future<bool> installListening();

  /// 받아쓰기를 시작한다. [onText] 는 듣는 동안 지금까지의 글을 계속 넘기고,
  /// 끝나면 [onDone] 이 마지막 글(없으면 빈 글)과 함께 한 번 불린다.
  void listen({
    required void Function(String text) onText,
    required void Function(String text, VoiceError? error) onDone,
  });

  /// 받아쓰기를 멈춘다. 들은 데까지는 [listen] 의 onDone 으로 넘어온다.
  void stopListening();

  /// 읽어 주기에 쓸 모델 파일을 받을 곳(이 컴퓨터의 앱 서버나 Hugging Face)이 있는지.
  Future<bool> checkSpeaking();

  /// 읽어 주기를 미리 준비한다(소리 장치 열기, 모델 불러오기 시작).
  /// 브라우저가 소리를 내게 하려면 사용자가 누른 순간에 불러야 한다.
  void prepareSpeaking();

  /// 글을 한국어로 읽어 준다. 읽던 것이 있으면 멈추고 새로 읽는다.
  /// 소리를 만들지 못하면 false.
  Future<bool> speak(String text);

  void stopSpeaking();
}
