import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/features/stitch/scene_composer.dart';
import 'package:night_call/models/story.dart';

import 'support/fakes.dart';

/// backend/prompts.py 의 이름 목록을 읽는다.
List<String> pythonNames(String variable) {
  final source = File('backend/prompts.py').readAsStringSync();
  final body = RegExp('$variable = \\(([^)]*)\\)')
      .firstMatch(source)!
      .group(1)!;
  return [for (final m in RegExp(r'"(\w+)"').allMatches(body)) m.group(1)!];
}

/// 그림을 실제로 그려 보고 크기를 잰다.
ui.Rect bounds(SceneSpec scene, int seed) {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  for (final stitch in composeScene(scene, seed)) {
    stitch(canvas);
  }
  recorder.endRecording().dispose();
  return ui.Offset.zero & sceneSize;
}

SceneSpec spec(String background, String weather, List<String> things) =>
    SceneSpec(
      description: '',
      background: background,
      weather: weather,
      objects: things,
    );

void main() {
  final backgrounds = pythonNames('BACKGROUNDS');
  final weathers = pythonNames('WEATHERS');
  final objects = pythonNames('OBJECTS');

  test('서버가 고를 수 있는 모든 이름으로 그림을 그린다', () {
    for (final background in backgrounds) {
      for (final weather in weathers) {
        for (var i = 0; i < objects.length; i += 3) {
          final scene = spec(background, weather, [
            'person',
            'person',
            'person',
            ...objects.skip(i).take(3),
          ]);
          expect(composeScene(scene, i), isNotEmpty);
          bounds(scene, i);
        }
      }
    }
  });

  test('사물 하나하나가 그림에 실을 더한다', () {
    final base = composeScene(spec('plain', 'clear', ['person']), 0).length;
    for (final name in objects.where((o) => o != 'person')) {
      final more = composeScene(spec('plain', 'clear', ['person', name]), 0);
      expect(more.length, greaterThan(base), reason: name);
    }
  });

  test('모르는 이름이 와도 그림을 만든다', () {
    expect(
      composeScene(spec('moon-base', 'fog', ['spaceship']), 0),
      isNotEmpty,
    );
  });

  test('같은 장면과 번호는 같은 그림, 번호가 다르면 다른 그림', () {
    expect(
      composeScene(rainScene, 3).length,
      composeScene(rainScene, 3).length,
    );
    expect(
      composeScene(cafeScene, 0).length,
      isNot(composeScene(rainScene, 0).length),
    );
  });
}
