import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../models/story.dart';

/// 참고 사진에서 읽은 색감과 밝기. 사진은 이 기기 안에서만 읽고 어디로도 보내지 않는다.
///
/// 그림은 장면 정보로 수놓는 실뜨기라서, 사진 속 사물을 옮기지는 않는다. 대신 사진의
/// 대표 색을 실 색에 살짝 입히고, 일기에 날씨가 없을 때만 사진의 밝기로 하늘을 고른다.
class PhotoMood {
  const PhotoMood({required this.tint, this.weather});

  /// 사진의 대표 색(ARGB).
  final int tint;

  /// 사진이 아주 어두우면 night, 흐리고 색이 옅으면 cloud. 그 밖에는 null.
  final String? weather;

  /// 장면에 사진의 느낌을 입힌다. 장소·인물·사건과 일기에 나온 날씨는 그대로다.
  SceneSpec applyTo(SceneSpec scene) => scene.copyWith(
    tint: tint,
    weather: scene.weather == 'clear' && weather != null
        ? weather
        : scene.weather,
  );

  /// 작은 크기로 줄인 RGBA 화소에서 읽는다. 색이 진한 화소일수록 대표 색에 많이 담는다.
  static PhotoMood? fromPixels(Uint8List rgba) {
    var r = 0.0, g = 0.0, b = 0.0, weight = 0.0;
    var light = 0.0, sat = 0.0, count = 0;
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      if (rgba[i + 3] < 16) continue;
      final pr = rgba[i] / 255, pg = rgba[i + 1] / 255, pb = rgba[i + 2] / 255;
      final hi = [pr, pg, pb].reduce((a, c) => a > c ? a : c);
      final lo = [pr, pg, pb].reduce((a, c) => a < c ? a : c);
      final s = hi == 0 ? 0.0 : (hi - lo) / hi;
      final w = 0.05 + s;
      r += pr * w;
      g += pg * w;
      b += pb * w;
      weight += w;
      light += 0.2126 * pr + 0.7152 * pg + 0.0722 * pb;
      sat += s;
      count++;
    }
    if (count == 0) return null;
    final lum = light / count;
    final saturation = sat / count;
    int channel(double v) => (v / weight * 255).round().clamp(0, 255);
    return PhotoMood(
      tint:
          0xFF000000 |
          channel(r) << 16 |
          channel(g) << 8 |
          channel(b),
      weather: lum < 0.28
          ? 'night'
          : saturation < 0.12 && lum < 0.75
          ? 'cloud'
          : null,
    );
  }
}

/// 사진 파일을 작게 풀어 [PhotoMood] 를 읽는다. 읽지 못하면 null.
Future<PhotoMood?> readPhotoMood(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 32);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    frame.image.dispose();
    codec.dispose();
    if (data == null) return null;
    return PhotoMood.fromPixels(data.buffer.asUint8List());
  } catch (_) {
    return null;
  }
}
