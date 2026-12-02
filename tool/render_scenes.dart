// 털실 그림을 PNG 로 뽑아 눈으로 확인한다.
// 실행: flutter test tool/render_scenes.dart --dart-define=OUT=폴더
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/features/stitch/scene_composer.dart';
import 'package:night_call/models/story.dart';

const _scenes = {
  'castle_rabbit_deer': SceneSpec(
    description: '',
    background: 'plain',
    weather: 'sun',
    objects: ['person', 'rabbit', 'deer', 'bird'],
  ),
  'rain_umbrella_cat': SceneSpec(
    description: '',
    background: 'street',
    weather: 'rain',
    objects: ['person', 'person', 'umbrella', 'cat'],
  ),
  'cafe_picnic': SceneSpec(
    description: '',
    background: 'cafe',
    weather: 'clear',
    objects: ['person', 'person', 'cup', 'cake', 'heart'],
  ),
  'sea_night_dog': SceneSpec(
    description: '',
    background: 'sea',
    weather: 'night',
    objects: ['person', 'dog', 'balloon'],
  ),
};

void main() {
  test('render', () async {
    final out = Directory(
      const String.fromEnvironment('OUT', defaultValue: 'build/scenes'),
    )..createSync(recursive: true);
    for (final MapEntry(key: name, value: scene) in _scenes.entries) {
      final watch = Stopwatch()..start();
      final stitches = composeScene(scene, 1);
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(
        ui.Offset.zero & sceneSize,
        ui.Paint()..color = const ui.Color(0xFFF1E8D8),
      );
      for (final stitch in stitches) {
        stitch(canvas);
      }
      final image = await recorder.endRecording().toImage(1200, 800);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print(
        '$name: ${stitches.length} stitches, ${watch.elapsedMilliseconds}ms',
      );
    }
  });
}
