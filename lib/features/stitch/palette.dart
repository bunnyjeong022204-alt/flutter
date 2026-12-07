import 'dart:ui';

import 'package:flutter/painting.dart' show HSLColor;

/// 바랜 그림책의 파스텔. 모든 그림이 같은 실만 써서 한 권처럼 보인다.
abstract final class Wool {
  static const sky = [
    Color(0xFFB9D2DC),
    Color(0xFFC9DDE2),
    Color(0xFFA8C5D6),
    Color(0xFFD9E5DF),
  ];
  static const skySwirl = [
    Color(0xFFA3C0D5),
    Color(0xFFD5E4E6),
    Color(0xFFB4CCD9),
  ];
  static const greySky = [
    Color(0xFFB4BFC8),
    Color(0xFFC5CDD2),
    Color(0xFFA3B1BF),
    Color(0xFFD0D5D6),
  ];
  static const greySwirl = [
    Color(0xFF98A8BA),
    Color(0xFFCBD2D8),
    Color(0xFFADB9C5),
  ];
  static const nightSky = [
    Color(0xFF59709A),
    Color(0xFF4A5F8A),
    Color(0xFF6D84AC),
    Color(0xFF3D5079),
  ];
  static const nightSwirl = [
    Color(0xFF37486F),
    Color(0xFF8399BC),
    Color(0xFF52699A),
  ];
  static const cloud = [
    Color(0xFFF4EDDD),
    Color(0xFFEADFCB),
    Color(0xFFFBF6EA),
  ];
  static const rainCloud = [
    Color(0xFFD6D6D4),
    Color(0xFFC4C7CA),
    Color(0xFFE4E1DA),
  ];
  static const sun = [
    Color(0xFFF6DC93),
    Color(0xFFF0C466),
    Color(0xFFE9AE57),
    Color(0xFFF3CF7C),
  ];
  static const moon = [Color(0xFFF8EFC8), Color(0xFFEFDFA2), Color(0xFFFBF5DA)];

  static const cliff = [
    Color(0xFFC79DB2),
    Color(0xFFB78AA2),
    Color(0xFFD7B6C3),
    Color(0xFFAE8FAE),
  ];
  static const meadow = [
    Color(0xFFA9BF83),
    Color(0xFF93AD70),
    Color(0xFFBECC95),
    Color(0xFF86A56D),
  ];
  static const hill = [Color(0xFF7D9C66), Color(0xFF6C8D5C), Color(0xFF90AB70)];
  static const path = [
    Color(0xFFE2C09C),
    Color(0xFFD6AD89),
    Color(0xFFECD5B6),
    Color(0xFFD9B7A4),
  ];
  static const sand = [Color(0xFFE9D3A9), Color(0xFFDFC291), Color(0xFFF1E1BF)];
  static const sea = [
    Color(0xFF7FA9BE),
    Color(0xFF668FAB),
    Color(0xFF9CC0CB),
    Color(0xFF547C9C),
  ];
  static const foam = Color(0xFFEFF2EA);

  static const stone = [
    Color(0xFFEDE6DE),
    Color(0xFFDFD5D1),
    Color(0xFFF7F1E8),
  ];
  static const roofRose = [
    Color(0xFFC9656F),
    Color(0xFFB55260),
    Color(0xFFD87F83),
  ];
  static const roofGold = [
    Color(0xFFDBAA4F),
    Color(0xFFC9933F),
    Color(0xFFE6C06C),
  ];
  static const roofBlue = [
    Color(0xFF8397B5),
    Color(0xFF6C80A2),
    Color(0xFF9DAECA),
  ];
  static const window = Color(0xFF6D6A86);
  static const door = Color(0xFF8A5F4A);

  static const trunk = [
    Color(0xFF8D6650),
    Color(0xFF72503F),
    Color(0xFFA8826A),
    Color(0xFF644537),
  ];
  static const birch = [
    Color(0xFFEDE8DC),
    Color(0xFFDAD3C6),
    Color(0xFFF8F4EA),
  ];
  static const leaves = [
    Color(0xFF5E9072),
    Color(0xFF4C7C63),
    Color(0xFF7FAC82),
    Color(0xFF6F9D8E),
  ];
  static const pine = [Color(0xFF55805B), Color(0xFF44694C), Color(0xFF6C9367)];
  static const youngLeaf = [
    Color(0xFFAFC177),
    Color(0xFF93AC62),
    Color(0xFFC6D08C),
  ];

  static const rose = Color(0xFFD3708F);
  static const blush = Color(0xFFE8A2B5);
  static const berry = Color(0xFFB04F72);
  static const red = Color(0xFFB9525E);
  static const cream = Color(0xFFF6EEDD);
  static const white = Color(0xFFFBF7EE);
  static const butter = Color(0xFFEBC35F);
  static const cornflower = Color(0xFF7390C0);
  static const lilac = Color(0xFFA98DBE);
  static const peach = Color(0xFFE59C7C);
  static const ink = Color(0xFF3B2E2B);
  static const skin = Color(0xFFE9BC9D);

  static const flowers = [rose, blush, berry, white, cornflower, lilac, peach];
}

/// 고른 색 조합으로 그림 전체를 다시 물들인다(2026-12-07 사용자 요청).
///
/// 실 색 하나하나를 색 조합에서 가장 가까운 색으로 바꾸되, 원래의 밝기를 반쯤 남겨
/// 하늘·땅·그림자처럼 밝고 어두운 결은 그대로 보이게 한다. [keep] 의 색(피부·눈·머리처럼
/// 다른 색을 쓸 수밖에 없는 것, 사용자가 직접 말한 색)과 그 밝고 어두운 변형은 바꾸지 않는다.
Color Function(Color) paletteTone(List<Color> palette, List<Color> keep) {
  final swatches = [for (final c in palette) HSLColor.fromColor(c)];
  final cache = <int, Color>{};

  bool kept(Color c) {
    for (final base in keep) {
      for (final end in const [Color(0xFF2A1B16), Color(0xFFFFFBF2)]) {
        if (_nearSegment(c, base, end)) return true;
      }
    }
    return false;
  }

  return (Color c) => cache.putIfAbsent(c.toARGB32(), () {
    if (kept(c)) return c;
    final hsl = HSLColor.fromColor(c);
    final grey = hsl.saturation < 0.12;
    HSLColor? best;
    var bestScore = double.infinity;
    for (final s in swatches) {
      final light = (hsl.lightness - s.lightness).abs();
      var hue = (hsl.hue - s.hue).abs();
      if (hue > 180) hue = 360 - hue;
      // 무채색 실은 밝기만 보고, 색 있는 실은 색상과 밝기를 함께 본다.
      final score = grey || s.saturation < 0.12
          ? light * 1.6 + (grey ? 0 : 0.35)
          : hue / 180 + light;
      if (score < bestScore) {
        bestScore = score;
        best = s;
      }
    }
    final s = best!;
    final lightness = (s.lightness * 0.5 + hsl.lightness * 0.5).clamp(0.0, 1.0);
    return s.withLightness(lightness).toColor().withValues(alpha: c.a);
  });
}

/// [c] 가 [base] 에서 [end] 쪽으로 섞은 색(darken·lighten 결과) 가까이에 있는지.
bool _nearSegment(Color c, Color base, Color end) {
  final bx = base.r, by = base.g, bz = base.b;
  final dx = end.r - bx, dy = end.g - by, dz = end.b - bz;
  final len = dx * dx + dy * dy + dz * dz;
  var t = len == 0
      ? 0.0
      : ((c.r - bx) * dx + (c.g - by) * dy + (c.b - bz) * dz) / len;
  t = t.clamp(0.0, 0.75);
  final ex = bx + dx * t - c.r, ey = by + dy * t - c.g, ez = bz + dz * t - c.b;
  return ex * ex + ey * ey + ez * ez < 0.0004;
}
