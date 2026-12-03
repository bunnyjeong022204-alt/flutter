import 'voice_service.dart';

VoiceService createPlatformVoice() => const NoVoice();

/// 음성 기능이 없는 곳(시험, 웹이 아닌 기기)에서 쓰는 구현.
class NoVoice implements VoiceService {
  const NoVoice();

  @override
  bool get canListen => false;

  @override
  bool get canSpeak => false;

  @override
  void listen({
    required void Function(String text) onText,
    required void Function(String text, VoiceError? error) onDone,
  }) => onDone('', VoiceError.unsupported);

  @override
  void stopListening() {}

  @override
  void speak(String text) {}

  @override
  void stopSpeaking() {}
}
