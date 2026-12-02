import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/features/stitch/cross_stitch.dart';
import 'package:night_call/features/stitch/scene_composer.dart';
import 'package:night_call/models/story.dart';

import 'support/fakes.dart';

/// 가로 [w]×세로 [h] 투명 바탕에 [shape] 안의 픽셀만 [value] 밝기로 채운다.
Uint8List canvas(
  int w,
  int h,
  bool Function(int x, int y) shape,
  int Function(int x, int y) value,
) {
  final data = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (!shape(x, y)) continue;
      final i = (y * w + x) * 4;
      final v = value(x, y);
      data[i] = data[i + 1] = data[i + 2] = v;
      data[i + 3] = 255;
    }
  }
  return data;
}

void main() {
  test('모양이 있는 칸만 수놓고 가장자리는 가장 어두운 실로 두른다', () {
    final size = (crossCell * 12).round();
    final pattern = buildCrossPattern(
      canvas(
        size,
        size,
        (x, y) =>
            x > 3 * crossCell &&
            x < 9 * crossCell &&
            y > 3 * crossCell &&
            y < 9 * crossCell,
        (x, y) => 200,
      ),
      size,
      size,
      0,
    );

    expect(pattern.at(0, 0), -1);
    expect(pattern.at(6, 6), 1, reason: '안쪽');
    final edge = [for (var x = 0; x < 12; x++) pattern.at(x, 6)]
        .firstWhere((c) => c >= 0);
    expect(edge, 0, reason: '가장자리 윤곽');
  });

  test('밝기가 크게 달라지는 경계에도 윤곽 실이 놓인다', () {
    final size = (crossCell * 12).round();
    final pattern = buildCrossPattern(
      canvas(size, size, (x, y) => true, (x, y) => x < size ~/ 2 ? 60 : 230),
      size,
      size,
      0,
    );

    final row = [for (var x = 0; x < 12; x++) pattern.at(x, 6)];
    expect(row[5], 0, reason: '어두운 쪽 경계: $row');
    expect(row[3], 1, reason: '안쪽: $row');
  });

  test('실 색은 장면 번호마다 정해진 세 가지다', () {
    final pattern = buildCrossPattern(Uint8List(4 * 4 * 4), 4, 4, 1);
    expect(pattern.palette, hasLength(3));
    expect(pattern.palette, crossPalettes[1]);
  });

  test('도안을 위에서 아래로 수놓는 동작으로 바꾼다', () {
    final size = (crossCell * 12).round();
    final pattern = buildCrossPattern(
      canvas(
        size,
        size,
        (x, y) => x > 20 && y > 20 && x < 90 && y < 90,
        (x, y) => 120,
      ),
      size,
      size,
      0,
    );
    final stitched = pattern.cells.where((c) => c >= 0).length;

    final actions = crossStitches(pattern, 0, batch: 10);

    expect(stitched, greaterThan(20));
    expect(actions.length, (stitched / 10).ceil());
  });

  test('같은 장면은 모양이 있는 것만 담아도 그려진다', () {
    final full = composeScene(cafeScene, 0);
    final shapes = composeScene(cafeScene, 0, silhouette: true);
    expect(shapes, isNotEmpty);
    expect(shapes.length, lessThan(full.length));
  });

  test('장면을 실제 그림으로 그려 자수로 바꾼다', () async {
    for (final scene in [cafeScene, rainScene]) {
      final cross = await composeCrossStitch(scene, 3);
      expect(cross.length, greaterThan(20));
    }
  });

  test('화풍은 저장했다 읽어도 그대로이고, 없으면 털실이다', () {
    final page = record(date: DateTime(2026, 12, 1)).page
        .copyWith(style: PictureStyle.cross);
    expect(StoryPage.fromJson(page.toJson()).style, PictureStyle.cross);

    final old = page.toJson()..remove('style');
    expect(StoryPage.fromJson(old).style, PictureStyle.yarn);
  });
}
