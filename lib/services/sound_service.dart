import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// 효과음을 실제로 내는 부분. 테스트에서는 가짜로 바꾼다.
abstract interface class SoundPlayer {
  Future<void> playConnection();
  Future<void> dispose();
}

class AssetSoundPlayer implements SoundPlayer {
  AudioPlayer? _player;

  @override
  Future<void> playConnection() async {
    final player = _player ??= AudioPlayer();
    await player.stop();
    await player.play(AssetSource('sounds/connect.wav'));
  }

  @override
  Future<void> dispose() async => _player?.dispose();
}

/// 효과음은 기본으로 켜져 있다(사용자 결정, 2026-12-03). 켜고 끄는 아이콘은 화면에 두지 않고,
/// 설정의 ‘효과음’ 스위치로 바꾼다. 꺼져 있으면 어떤 효과음도 내지 않는다.
class SoundController extends ChangeNotifier {
  SoundController(this._player, [this._enabled = true]);

  final SoundPlayer _player;
  bool _enabled;

  bool get enabled => _enabled;

  void toggle() {
    _enabled = !_enabled;
    notifyListeners();
    if (_enabled) playConnection();
  }

  /// 설정의 스위치에서 쓴다. 켜면 들어 볼 수 있게 한 번 울린다.
  void setEnabled(bool on) {
    if (on != _enabled) toggle();
  }

  void playConnection() {
    if (!_enabled) return;
    // 소리를 못 내는 환경이어도 통화는 이어져야 한다.
    unawaited(
      _player.playConnection().catchError((Object error) {
        debugPrint('효과음을 재생하지 못했어요: $error');
      }),
    );
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    super.dispose();
  }
}
