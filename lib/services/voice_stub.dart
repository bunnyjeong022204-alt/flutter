import 'voice_service.dart';

VoiceService createPlatformVoice() => const NoVoice();

/// 음성 기능이 없는 곳(시험, 웹이 아닌 기기)에서 쓰는 구현.
class NoVoice implements VoiceService {
  const NoVoice();

  @override
  Future<ListenSupport> checkListening() async => ListenSupport.unsupported;

  @override
  Future<bool> installListening() async => false;

  @override
  void listen({
    required void Function(String text) onText,
    required void Function(String text, VoiceError? error) onDone,
  }) => onDone('', VoiceError.unsupported);

  @override
  void stopListening() {}

  @override
  Future<bool> checkSpeaking() async => false;

  @override
  void prepareSpeaking() {}

  @override
  Future<bool> speak(String text) async => false;

  @override
  void stopSpeaking() {}
}
