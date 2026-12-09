import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'voice_service.dart';

VoiceService createPlatformVoice() => WebVoice();

/// 기기 안에서만 처리하는 웹 음성.
///
/// - 받아쓰기: Web Speech API 의 기기 내 모드(`processLocally = true`)만 쓴다.
///   브라우저가 이 모드를 모르거나, 한국어를 기기 안에서 처리할 수 없다고 하면 듣지 않는다.
///   클라우드 인식(기본 모드)으로 넘기는 길은 없다.
/// - 읽어 주기: `web/voice/local_voice.js` 가 Supertonic 3 을 브라우저 안에서 돌린다.
///   모델은 앱 서버(/voice/)에 없으면 Hugging Face 에서 받아 브라우저 저장소에 둔다.
class WebVoice implements VoiceService {
  static const _lang = 'ko-KR';
  static const _modulePath = './voice/local_voice.js';

  JSObject? _recognition;
  String _final = '';
  String _interim = '';
  VoiceError? _error;
  void Function(String, VoiceError?)? _onDone;
  JSObject? _tts;
  Future<JSObject?>? _loading;

  static JSFunction? get _constructor {
    final g = globalContext;
    for (final name in ['SpeechRecognition', 'webkitSpeechRecognition']) {
      final c = g[name];
      if (c != null && c.isA<JSFunction>()) return c as JSFunction;
    }
    return null;
  }

  /// 기기 내 모드를 아는 브라우저인지. 모르면 설정해도 클라우드로 갈 수 있어 쓰지 않는다.
  static bool get _knowsLocal {
    final make = _constructor;
    if (make == null || !make.has('available') || !make.has('install')) {
      return false;
    }
    try {
      final r = make.callAsConstructor<JSObject>();
      return r.has('processLocally');
    } catch (_) {
      return false;
    }
  }

  static JSObject _options() {
    final o = JSObject();
    o['langs'] = [_lang.toJS].toJS;
    o['processLocally'] = true.toJS;
    return o;
  }

  @override
  Future<ListenSupport> checkListening() async {
    if (!_knowsLocal) return ListenSupport.unsupported;
    try {
      final result = await _constructor!
          .callMethod<JSPromise<JSString>>('available'.toJS, _options())
          .toDart;
      return switch (result.toDart) {
        'available' => ListenSupport.ready,
        'downloadable' => ListenSupport.needsDownload,
        'downloading' => ListenSupport.downloading,
        _ => ListenSupport.unsupported,
      };
    } catch (_) {
      return ListenSupport.unsupported;
    }
  }

  @override
  Future<bool> installListening() async {
    if (!_knowsLocal) return false;
    try {
      final ok = await _constructor!
          .callMethod<JSPromise<JSBoolean>>('install'.toJS, _options())
          .toDart;
      if (!ok.toDart) return false;
    } catch (_) {
      return false;
    }
    return await checkListening() == ListenSupport.ready;
  }

  @override
  void listen({
    required void Function(String text) onText,
    required void Function(String text, VoiceError? error) onDone,
  }) {
    final make = _constructor;
    if (make == null || !_knowsLocal) {
      onDone('', VoiceError.unsupported);
      return;
    }
    stopListening();
    _final = '';
    _interim = '';
    _error = null;

    final r = make.callAsConstructor<JSObject>();
    r['processLocally'] = true.toJS;
    // 기기 내 모드가 실제로 켜졌는지 다시 읽어 확인한다. 아니면 시작하지 않는다.
    final local = r['processLocally'];
    if (local == null ||
        !local.isA<JSBoolean>() ||
        !(local as JSBoolean).toDart) {
      onDone('', VoiceError.unsupported);
      return;
    }
    _onDone = onDone;
    r['lang'] = _lang.toJS;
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
        'not-allowed' => VoiceError.denied,
        'no-speech' => VoiceError.noSpeech,
        'aborted' => null,
        // 기기 안에서 처리할 수 없다는 뜻. 클라우드로 다시 시도하지 않는다.
        'language-not-supported' ||
        'service-not-allowed' ||
        'network' => VoiceError.unsupported,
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

  Future<JSObject?> _module() {
    final tts = _tts;
    if (tts != null) return Future.value(tts);
    return _loading ??= importModule(_modulePath.toJS).toDart
        .then<JSObject?>((m) => _tts = m)
        .catchError((Object _) {
          _loading = null;
          return null;
        });
  }

  @override
  Future<bool> checkSpeaking() async {
    final m = await _module();
    if (m == null) return false;
    try {
      final ok = await m
          .callMethod<JSPromise<JSBoolean>>('available'.toJS)
          .toDart;
      return ok.toDart;
    } catch (_) {
      return false;
    }
  }

  @override
  void prepareSpeaking() {
    final m = _tts;
    if (m != null) {
      m.callMethod<JSAny?>('prepare'.toJS);
    } else {
      _module().then((m) => m?.callMethod<JSAny?>('prepare'.toJS));
    }
  }

  @override
  Future<bool> speak(String text) async {
    if (text.trim().isEmpty) return true;
    final m = await _module();
    if (m == null) return false;
    try {
      final ok = await m
          .callMethod<JSPromise<JSBoolean>>('speak'.toJS, text.toJS)
          .toDart;
      return ok.toDart;
    } catch (_) {
      return false;
    }
  }

  @override
  void stopSpeaking() {
    _tts?.callMethod<JSAny?>('stop'.toJS);
  }
}
