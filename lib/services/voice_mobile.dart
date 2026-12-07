import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import 'voice_service.dart';
import 'voice_stub.dart';

VoiceService createPlatformVoice() =>
    Platform.isAndroid ? AndroidVoice() : const NoVoice();

/// Android SpeechRecognizer on-device 경로만 호출한다. 온라인 recognizer fallback은 없다.
class AndroidVoice implements VoiceService {
  static const _methods = MethodChannel('nightcall/voice');
  static const _events = EventChannel('nightcall/voice_events');
  StreamSubscription<Object?>? _subscription;

  @override
  Future<ListenSupport> checkListening() async {
    try {
      final available =
          await _methods.invokeMethod<bool>('checkOnDevice') ?? false;
      return available ? ListenSupport.ready : ListenSupport.unsupported;
    } on PlatformException {
      return ListenSupport.unsupported;
    }
  }

  @override
  Future<bool> installListening() async => false;

  @override
  void listen({
    required void Function(String text) onText,
    required void Function(String text, VoiceError? error) onDone,
  }) {
    stopListening();
    var finalText = '';
    var completed = false;
    _subscription = _events.receiveBroadcastStream().listen(
      (event) {
        if (event is! Map) return;
        final text = event['text'];
        if (text is String) {
          if (event['final'] == true) finalText = _join(finalText, text);
          onText(_join(finalText, event['final'] == true ? '' : text));
        }
        if (event['type'] == 'done' || event['type'] == 'error') {
          completed = true;
          final code = event['error'];
          onDone(finalText, switch (code) {
            'permission' => VoiceError.denied,
            'no_speech' => VoiceError.noSpeech,
            'unsupported' || 'language' => VoiceError.unsupported,
            null => null,
            _ => VoiceError.failed,
          });
          _subscription?.cancel();
          _subscription = null;
        }
      },
      onError: (_) {
        if (!completed) onDone(finalText, VoiceError.failed);
        _subscription = null;
      },
    );
    _methods.invokeMethod<void>('startOnDevice').catchError((Object _) {
      if (!completed) onDone(finalText, VoiceError.failed);
      _subscription?.cancel();
      _subscription = null;
    });
  }

  static String _join(String a, String b) {
    if (a.trim().isEmpty) return b.trim();
    if (b.trim().isEmpty) return a.trim();
    return '${a.trim()} ${b.trim()}';
  }

  @override
  void stopListening() {
    _methods.invokeMethod<void>('stop').catchError((Object _) {});
  }

  @override
  Future<bool> checkSpeaking() async => false;
  @override
  void prepareSpeaking() {}
  @override
  Future<bool> speak(String text) async => false;
  @override
  void stopSpeaking() {}
}
