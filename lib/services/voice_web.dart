import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'voice_service.dart';

VoiceService createPlatformVoice() => WebVoice();

/// 브라우저의 Web Speech API(SpeechRecognition, speechSynthesis)를 쓰는 구현.
class WebVoice implements VoiceService {
  JSObject? _recognition;
  String _final = '';
  String _interim = '';
  VoiceError? _error;
  void Function(String, VoiceError?)? _onDone;

  static JSFunction? get _constructor {
    final g = globalContext;
    final standard = g['SpeechRecognition'];
    if (standard != null && standard.isA<JSFunction>()) {
      return standard as JSFunction;
    }
    final prefixed = g['webkitSpeechRecognition'];
    if (prefixed != null && prefixed.isA<JSFunction>()) {
      return prefixed as JSFunction;
    }
    return null;
  }

  static JSObject? get _synth {
    final s = globalContext['speechSynthesis'];
    return s != null && s.isA<JSObject>() ? s as JSObject : null;
  }

  @override
  bool get canListen => _constructor != null;

  @override
  bool get canSpeak =>
      _synth != null && globalContext['SpeechSynthesisUtterance'] != null;

  @override
  void listen({
    required void Function(String text) onText,
    required void Function(String text, VoiceError? error) onDone,
  }) {
    final make = _constructor;
    if (make == null) {
      onDone('', VoiceError.unsupported);
      return;
    }
    stopListening();
    _final = '';
    _interim = '';
    _error = null;
    _onDone = onDone;

    final r = make.callAsConstructor<JSObject>();
    r['lang'] = 'ko-KR'.toJS;
    r['interimResults'] = true.toJS;
    r['continuous'] = true.toJS;
    r['maxAlternatives'] = 1.toJS;

    r['onresult'] = ((JSObject event) {
      final results = event['results'] as JSObject;
      final length = (results['length'] as JSNumber).toDartInt;
      final start = (event['resultIndex'] as JSNumber).toDartInt;
      var interim = '';
      for (var i = start; i < length; i++) {
        final result = results.callMethod<JSObject>('item'.toJS, i.toJS);
        final best = result.callMethod<JSObject>('item'.toJS, 0.toJS);
        final text = (best['transcript'] as JSString).toDart;
        if ((result['isFinal'] as JSBoolean).toDart) {
          _final = _join(_final, text);
        } else {
          interim = _join(interim, text);
        }
      }
      _interim = interim;
      onText(_join(_final, _interim));
    }).toJS;

    r['onerror'] = ((JSObject event) {
      final code = (event['error'] as JSString?)?.toDart ?? '';
      _error = switch (code) {
        'not-allowed' || 'service-not-allowed' => VoiceError.denied,
        'no-speech' => VoiceError.noSpeech,
        'aborted' => null,
        _ => VoiceError.failed,
      };
    }).toJS;

    r['onend'] = ((JSAny? _) {
      final done = _onDone;
      _onDone = null;
      _recognition = null;
      // 멈춘 순간 아직 확정되지 않은 말도 버리지 않는다.
      done?.call(_join(_final, _interim), _error);
    }).toJS;

    _recognition = r;
    try {
      r.callMethod<JSAny?>('start'.toJS);
    } catch (_) {
      _recognition = null;
      _onDone = null;
      onDone('', VoiceError.failed);
    }
  }

  static String _join(String a, String b) {
    final x = a.trim(), y = b.trim();
    if (x.isEmpty) return y;
    if (y.isEmpty) return x;
    return '$x $y';
  }

  @override
  void stopListening() {
    final r = _recognition;
    if (r == null) return;
    try {
      r.callMethod<JSAny?>('stop'.toJS);
    } catch (_) {
      final done = _onDone;
      _onDone = null;
      _recognition = null;
      done?.call(_join(_final, _interim), _error);
    }
  }

  @override
  void speak(String text) {
    final synth = _synth;
    final make = globalContext['SpeechSynthesisUtterance'];
    if (synth == null || make == null || text.trim().isEmpty) return;
    synth.callMethod<JSAny?>('cancel'.toJS);
    final utterance = (make as JSFunction).callAsConstructor<JSObject>(
      text.toJS,
    );
    utterance['lang'] = 'ko-KR'.toJS;
    utterance['rate'] = 1.0.toJS;
    synth.callMethod<JSAny?>('speak'.toJS, utterance);
  }

  @override
  void stopSpeaking() {
    _synth?.callMethod<JSAny?>('cancel'.toJS);
  }
}
