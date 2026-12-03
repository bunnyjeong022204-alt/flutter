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

  test('표정과 몽환적 여부를 저장하고, 없으면 차분한 현실 장면이다', () {
    const scene = SceneSpec(
      description: '버스 안에서 자리를 양보하는 순간',
      background: 'bus',
      weather: 'clear',
      objects: ['person', 'person'],
      expression: 'smile',
      dreamy: true,
    );
    final back = SceneSpec.fromJson(scene.toJson());
    expect(back.expression, 'smile');
    expect(back.dreamy, isTrue);

    final old = SceneSpec.fromJson({
      'background': 'street',
      'weather': 'clear',
      'objects': ['person'],
    });
    expect(old.expression, 'calm');
    expect(old.dreamy, isFalse);
    expect(
      SceneSpec.fromJson({...scene.toJson(), 'expression': 'furious'})
          .expression,
      'calm',
    );
  });

  test('서버와 같은 표정·자세 이름을 쓰고, 자세는 저장된다', () {
    expect(SceneSpec.expressions, pythonNames('EXPRESSIONS'));
    expect(SceneSpec.poses, pythonNames('POSES'));
    const lying = SceneSpec(
      description: '',
      background: 'room',
      weather: 'clear',
      objects: ['person', 'bed'],
      pose: 'lie',
      expression: 'sleepy',
    );
    final back = SceneSpec.fromJson(lying.toJson());
    expect(back.pose, 'lie');
    expect(back.expression, 'sleepy');
    expect(
      SceneSpec.fromJson({...lying.toJson(), 'pose': 'fly'}).pose,
      'stand',
    );
  });

  test('말한 수만큼 사람과 동물을 그린다', () {
    int count(List<String> things) =>
        composeScene(spec('park', 'clear', things), 1).length;
    expect(
      count(['person', 'dog', 'dog']),
      greaterThan(count(['person', 'dog'])),
    );
    expect(
      count(['person', 'person', 'person', 'person']),
      greaterThan(count(['person', 'person', 'person'])),
    );
  });

  test('모든 자세와 표정을 방·연습실·바깥에서 그린다', () {
    for (final background in [
      'room',
      'studio',
      'plain',
      'park',
      'cafe',
      'school',
      'restaurant',
    ]) {
      for (final pose in SceneSpec.poses) {
        for (final expression in SceneSpec.expressions) {
          final scene = SceneSpec(
            description: '',
            background: background,
            weather: 'night',
            objects: const ['person', 'person', 'dog', 'cat', 'bed', 'cup'],
            pose: pose,
            expression: expression,
            tint: 0xFF3366AA,
          );
          expect(composeScene(scene, 2), isNotEmpty);
          bounds(scene, 2);
          expect(composeScene(scene, 2, silhouette: true), isNotEmpty);
        }
      }
    }
  });

  test('몽환적이면 같은 장면에 연출만 더해진다', () {
    for (final background in ['street', 'bus', 'subway', 'cafe']) {
      final plain = composeScene(spec(background, 'clear', ['person']), 2);
      final dreamy = composeScene(
        SceneSpec(
          description: '',
          background: background,
          weather: 'clear',
          objects: const ['person'],
          dreamy: true,
        ),
        2,
      );
      expect(dreamy.length, greaterThan(plain.length), reason: background);
    }
  });

  test('버스·지하철은 언덕 풍경과 다른 실내 그림이다', () {
    final street = composeScene(spec('street', 'clear', ['person']), 4).length;
    final bus = composeScene(spec('bus', 'clear', ['person']), 4).length;
    final subway = composeScene(spec('subway', 'clear', ['person']), 4).length;
    expect(bus, isNot(street));
    expect(subway, isNot(bus));
    // 표정마다 다른 얼굴을 수놓는다.
    final faces = {
      for (final face in SceneSpec.expressions)
        composeScene(
          SceneSpec(
            description: '',
            background: 'bus',
            weather: 'clear',
            objects: const ['person'],
            expression: face,
          ),
          4,
        ).length,
    };
    expect(faces.length, greaterThan(1));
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
