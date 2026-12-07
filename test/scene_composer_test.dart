import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show Color, HSLColor;
import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/features/decorate/decor_choices.dart';
import 'package:night_call/features/stitch/figures.dart';
import 'package:night_call/features/stitch/objects.dart';
import 'package:night_call/features/stitch/palette.dart';
import 'package:night_call/features/stitch/scene_composer.dart';
import 'package:night_call/features/stitch/yarn.dart';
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

/// backend 파이썬 파일의 dict 이름들.
Set<String> pythonDictKeys(String file, String variable) {
  final source = File('backend/$file').readAsStringSync();
  final body = RegExp('$variable = \\{([^}]*)\\}')
      .firstMatch(source)!
      .group(1)!;
  return {for (final m in RegExp(r'"(\w+)":').allMatches(body)) m.group(1)!};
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

  test('서기·의자에 앉기·쪼그려 앉기·엎드려 눕기는 서로 다른 모습이고, 누우면 침대나 돗자리에 눕는다', () {
    SceneSpec posed(String background, String pose, [List<String>? things]) =>
        SceneSpec(
          description: '',
          background: background,
          weather: 'clear',
          objects: things ?? const ['person'],
          pose: pose,
        );
    for (final background in ['room', 'park', 'school']) {
      final counts = {
        for (final pose in ['stand', 'sit', 'squat', 'lie'])
          pose: composeScene(posed(background, pose), 2).length,
      };
      expect(counts.values.toSet(), hasLength(4), reason: background);
    }
    // 방이 아니어도 침대를 말했으면 침대 위에 눕는다.
    expect(
      composeScene(posed('school', 'lie', ['person', 'bed']), 2).length,
      isNot(composeScene(posed('school', 'lie'), 2).length),
    );
  });

  test('색 조합 이름은 서버와 같고, 고른 색 조합에 따라 그림이 달라진다', () async {
    expect(
      DecorChoices.paletteColors.keys.toSet(),
      pythonDictKeys('decor.py', 'PALETTES'),
    );
    SceneSpec room(String? palette) => SceneSpec(
      description: '',
      background: 'room',
      weather: 'clear',
      objects: const ['person', 'person'],
      palette: palette,
    );
    Future<List<int>> pixels(SceneSpec scene) async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder)..scale(0.1);
      for (final stitch in composeScene(scene, 1)) {
        stitch(canvas);
      }
      final image = await recorder.endRecording().toImage(120, 80);
      final data = await image.toByteData();
      image.dispose();
      return data!.buffer.asUint8List().toList();
    }

    final plain = await pixels(room(null));
    for (final p in DecorChoices.paletteColors.keys) {
      expect(await pixels(room(p)), isNot(plain), reason: p);
    }
  });

  test('색 조합을 고르면 실 색이 그 색 중심이 되고, 피부·눈·머리와 직접 말한 색은 그대로다', () {
    const espresso = [
      Color(0xFF0A0908),
      Color(0xFF49111C),
      Color(0xFFF2F4F3),
      Color(0xFFA9927D),
      Color(0xFF5E503F),
    ];
    final tone = paletteTone(espresso, [Wool.skin, Wool.ink]);
    double hueGap(Color a, Color b) {
      final d =
          (HSLColor.fromColor(a).hue - HSLColor.fromColor(b).hue).abs() % 360;
      return d > 180 ? 360 - d : d;
    }

    // 하늘색 실은 하늘색으로 남지 않고 색 조합의 색으로 바뀐다.
    final sky = tone(Wool.sky.first);
    expect(sky, isNot(Wool.sky.first));
    expect(
      espresso.any(
        (p) => hueGap(p, sky) < 1 || HSLColor.fromColor(sky).saturation < 0.15,
      ),
      isTrue,
    );
    // 피부·눈과 그 밝고 어두운 변형은 그대로다.
    expect(tone(Wool.skin), Wool.skin);
    expect(tone(darken(Wool.skin, 0.12)), darken(Wool.skin, 0.12));
    expect(tone(Wool.ink), Wool.ink);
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

  test('자유 요청의 인물·물건 조건을 저장하고, 모든 배경에서 그린다', () {
    const scene = SceneSpec(
      description: '',
      background: 'school',
      weather: 'clear',
      objects: ['person', 'person', 'tteokbokki', 'tumbler', 'clock'],
      hair: 'blonde',
      hairLength: 'short',
      outfit: 'red',
      genders: ['f', 'm'],
      held: ['tteokbokki', 'tumbler'],
      unmet: ['고래는 그릴 수 없는 그림이에요'],
    );
    final back = SceneSpec.fromJson(scene.toJson());
    expect(back.hair, 'blonde');
    expect(back.hairLength, 'short');
    expect(back.outfit, 'red');
    expect(back.genders, ['f', 'm']);
    expect(back.held, ['tteokbokki', 'tumbler']);
    expect(back.unmet, ['고래는 그릴 수 없는 그림이에요']);
    expect(wishUnmetText(back.unmet), '고래는 그릴 수 없는 그림이에요.');
    expect(back.blocked, isFalse);
    expect(
      SceneSpec.fromJson({...back.toJson(), 'blocked': true}).blocked,
      isTrue,
    );
    // 예전에 저장한 장면에는 없는 칸이다.
    final old = SceneSpec.fromJson(spec('plain', 'clear', ['person']).toJson());
    expect(old.hair, isNull);
    expect(old.held, isEmpty);
    expect(old.unmet, isEmpty);

    for (final background in backgrounds) {
      for (final pose in SceneSpec.poses) {
        final drawn = SceneSpec.fromJson({
          ...scene.toJson(),
          'background': background,
          'pose': pose,
          'objects': [...scene.objects, 'plant', 'frame', 'lamp', 'flower'],
          'held': ['flower', 'tteokbokki'],
        });
        expect(composeScene(drawn, 3), isNotEmpty, reason: '$background $pose');
        bounds(drawn, 3);
      }
    }
  });

  test('손에 들 음식은 종류마다 모양이 다르다', () {
    const foods = [
      'tteokbokki',
      'gimbap',
      'noodles',
      'pizza',
      'burger',
      'chicken',
      'sushi',
      'stew',
      'bread',
      'icecream',
      'donut',
      'fruit',
      'food',
    ];
    final counts = {
      for (final f in foods)
        f: composeScene(
          SceneSpec(
            description: '',
            background: 'plain',
            weather: 'clear',
            objects: ['person', f],
            held: [f],
          ),
          0,
        ).length,
    };
    for (final f in foods) {
      expect(handItems, contains(f));
    }
    // 같은 실 수가 거의 없을 만큼 저마다 다른 도안이다.
    expect(counts.values.toSet().length, greaterThan(foods.length - 3));
  });

  test('자유 요청의 색 이름은 서버(wish_rules.py)와 같고, 모두 실 색이 있다', () {
    final source = File('backend/wish_rules.py').readAsStringSync();
    final body = RegExp(r'COLORS = \[([\s\S]*?)\n\]')
        .firstMatch(source)!
        .group(1)!;
    final names = [
      for (final m in RegExp(r'\("(\w+)",').allMatches(body)) m.group(1)!,
    ];
    expect(names, isNotEmpty);
    for (final name in names) {
      expect(namedColors(name), isNotNull, reason: name);
    }
    expect(namedColors(null), isNull);
  });
}
