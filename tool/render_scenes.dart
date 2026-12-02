// 그림을 PNG 로 뽑아 눈으로 확인한다.
// 실행: flutter test tool/render_scenes.dart --dart-define=OUT=폴더
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/features/stitch/cross_stitch.dart';
import 'package:night_call/features/stitch/scene_composer.dart';
import 'package:night_call/models/story.dart';

const _scenes = {
  // 버스 안에서 자리를 양보하고 서로 웃은 일
  'bus_seat_smile': SceneSpec(
    description: '버스 안에서 할머니께 자리를 양보하는 순간',
    background: 'bus',
    weather: 'clear',
    objects: ['person', 'person'],
    expression: 'smile',
  ),
  'bus_seat_smile_dreamy': SceneSpec(
    description: '버스 안에서 할머니께 자리를 양보하는 순간',
    background: 'bus',
    weather: 'clear',
    objects: ['person', 'person'],
    expression: 'smile',
    dreamy: true,
  ),
  'subway_rain_phone': SceneSpec(
    description: '비 오는 날 지하철에서 친구를 만나 놀란 순간',
    background: 'subway',
    weather: 'rain',
    objects: ['person', 'person', 'umbrella', 'phone'],
    expression: 'surprised',
  ),
  'street_realistic': SceneSpec(
    description: '',
    background: 'street',
    weather: 'clear',
    objects: ['person', 'person', 'cup'],
    expression: 'smile',
  ),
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

Future<void> _save(
  List<dynamic> stitches,
  Directory out,
  String name,
  ui.Color bg,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(ui.Offset.zero & sceneSize, ui.Paint()..color = bg);
  for (final stitch in stitches) {
    stitch(canvas);
  }
  final image = await recorder.endRecording().toImage(1200, 800);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File('${out.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  test('render', () async {
    final out = Directory(
      const String.fromEnvironment('OUT', defaultValue: 'build/scenes'),
    )..createSync(recursive: true);
    for (final MapEntry(key: name, value: scene) in _scenes.entries) {
      await _save(
        composeScene(scene, 1),
        out,
        name,
        const ui.Color(0xFFF1E8D8),
      );
      final cross = await composeCrossStitch(scene, 1);
      await _save(cross, out, '${name}_cross', const ui.Color(0xFFFAF6EC));
      // ignore: avoid_print
      print('$name: yarn + cross ${cross.length} batches');
    }
  });
}
