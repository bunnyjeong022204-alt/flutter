import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../models/story.dart';
import 'scene_composer.dart';
import 'yarn.dart';

/// 십자수의 한 칸 크기(그림 좌표). 천의 구멍도 이 간격으로 뚫려 있다.
const crossCell = 10.0;

/// 실 색 묶음. 어두운 것부터 밝은 것까지 세 가지만 쓴다.
const crossPalettes = [
  [ui.Color(0xFF5B3A66), ui.Color(0xFF7DB9A0), ui.Color(0xFFD7B6DA)],
  [ui.Color(0xFF2E3F6E), ui.Color(0xFFE07A5F), ui.Color(0xFFF2CC8F)],
  [ui.Color(0xFF3D5A47), ui.Color(0xFFC9748F), ui.Color(0xFFEFD9A8)],
  [ui.Color(0xFF7A2E3E), ui.Color(0xFF5E8C8A), ui.Color(0xFFE8C4B8)],
];

/// 칸마다 어떤 실로 수놓을지 정한 도안. 색 번호 -1 은 수놓지 않는 칸이다.
class CrossPattern {
  const CrossPattern(this.columns, this.rows, this.cells, this.palette);

  final int columns;
  final int rows;

  /// 가로로 [columns] 칸씩, 위에서 아래로.
  final List<int> cells;
  final List<ui.Color> palette;

  int at(int x, int y) => cells[y * columns + x];
}

/// 모양이 있는 것만 그린 그림(투명 바탕)을 칸으로 나눠 실 색 세 가지로 가른다.
/// [rgba] 는 [width]×[height] 픽셀의 straight RGBA.
CrossPattern buildCrossPattern(
  Uint8List rgba,
  int width,
  int height,
  int seed,
) {
  final cell = crossCell.round();
  final columns = (width / cell).ceil();
  final rows = (height / cell).ceil();
  final coverage = List.filled(columns * rows, 0.0);
  final light = List.filled(columns * rows, 0.0);

  for (var cy = 0; cy < rows; cy++) {
    for (var cx = 0; cx < columns; cx++) {
      var covered = 0.0, brightness = 0.0, total = 0;
      for (var py = cy * cell; py < math.min(height, (cy + 1) * cell); py++) {
        for (var px = cx * cell; px < math.min(width, (cx + 1) * cell); px++) {
          final i = (py * width + px) * 4;
          final alpha = rgba[i + 3] / 255;
          total++;
          covered += alpha;
          brightness +=
              alpha *
              (0.299 * rgba[i] + 0.587 * rgba[i + 1] + 0.114 * rgba[i + 2]);
        }
      }
      final k = cy * columns + cx;
      coverage[k] = total == 0 ? 0 : covered / total;
      light[k] = covered == 0 ? 0 : brightness / covered;
    }
  }

  // 모양이 있는 칸만 수놓는다. 안쪽은 밝기로 중간·밝음 두 실로 가르고,
  // 모양의 가장자리와 밝기가 확 달라지는 경계는 가장 어두운 실로 윤곽을 두른다.
  const minimum = 0.4;
  bool covered(int x, int y) =>
      x >= 0 &&
      y >= 0 &&
      x < columns &&
      y < rows &&
      coverage[y * columns + x] >= minimum;

  final lit = [
    for (var k = 0; k < coverage.length; k++)
      if (coverage[k] >= minimum) light[k],
  ]..sort();
  final median = lit.isEmpty ? 0.0 : lit[lit.length ~/ 2];
  var thread = [
    for (var k = 0; k < coverage.length; k++)
      coverage[k] < minimum
          ? -1
          : light[k] <= median
          ? 1
          : 2,
  ];

  // 실 한 올 한 올의 무늬가 얼룩이 되지 않게, 이웃과 같은 색으로 모은다.
  List<int> gather(List<int> source) {
    final out = [...source];
    for (var cy = 0; cy < rows; cy++) {
      for (var cx = 0; cx < columns; cx++) {
        if (source[cy * columns + cx] < 0) continue;
        final votes = [0, 0, 0];
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final v = covered(cx + dx, cy + dy)
                ? source[(cy + dy) * columns + cx + dx]
                : -1;
            if (v >= 0) votes[v]++;
          }
        }
        var best = source[cy * columns + cx];
        for (var v = 1; v < 3; v++) {
          if (votes[v] > votes[best]) best = v;
        }
        out[cy * columns + cx] = best;
      }
    }
    return out;
  }

  thread = gather(gather(thread));

  // 윤곽: 가장자리 칸, 그리고 이웃과 밝기가 크게 다른 칸.
  const jump = 34.0;
  final outlined = [...thread];
  for (var cy = 0; cy < rows; cy++) {
    for (var cx = 0; cx < columns; cx++) {
      final k = cy * columns + cx;
      if (thread[k] < 0) continue;
      var edge = false;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final x = cx + dx, y = cy + dy;
        if (!covered(x, y)) {
          edge = true;
        } else if ((light[y * columns + x] - light[k]).abs() > jump &&
            light[k] < light[y * columns + x]) {
          edge = true;
        }
      }
      if (edge) outlined[k] = 0;
    }
  }
  thread = outlined;

  // 혼자 떨어진 칸은 지운다.
  thread = [
    for (var k = 0; k < thread.length; k++)
      thread[k] >= 0 && _neighbours(thread, columns, rows, k) == 0
          ? -1
          : thread[k],
  ];
  return CrossPattern(
    columns,
    rows,
    thread,
    crossPalettes[seed.abs() % crossPalettes.length],
  );
}

int _neighbours(List<int> cells, int columns, int rows, int k) {
  final cx = k % columns, cy = k ~/ columns;
  var count = 0;
  for (var dy = -1; dy <= 1; dy++) {
    for (var dx = -1; dx <= 1; dx++) {
      if (dx == 0 && dy == 0) continue;
      final x = cx + dx, y = cy + dy;
      if (x < 0 || y < 0 || x >= columns || y >= rows) continue;
      if (cells[y * columns + x] >= 0) count++;
    }
  }
  return count;
}

/// 도안을 수놓는 순서(윗줄부터)대로 [batch] 칸씩 묶은 동작으로 만든다.
List<Stitch> crossStitches(CrossPattern pattern, int seed, {int batch = 24}) {
  final random = math.Random(seed);
  final out = <Stitch>[];
  final pending = <({double x, double y, int thread, double tilt})>[];

  void flush() {
    if (pending.isEmpty) return;
    final cells = [...pending];
    pending.clear();
    out.add((canvas) {
      for (var thread = 0; thread < pattern.palette.length; thread++) {
        final mine = [
          for (final c in cells)
            if (c.thread == thread) c,
        ];
        if (mine.isEmpty) continue;
        final shadow = <ui.Offset>[];
        final body = <ui.Offset>[];
        final shine = <ui.Offset>[];
        for (final c in mine) {
          final pad = crossCell * 0.1;
          final a = ui.Offset(c.x + pad, c.y + pad + c.tilt);
          final b = ui.Offset(c.x + crossCell - pad, c.y + crossCell - pad);
          final d = ui.Offset(c.x + crossCell - pad, c.y + pad - c.tilt);
          final e = ui.Offset(c.x + pad, c.y + crossCell - pad);
          // 아래쪽 대각선을 먼저, 위쪽 대각선을 나중에 놓는다.
          for (final (from, to) in [(e, d), (a, b)]) {
            shadow.addAll([
              from + const ui.Offset(0.8, 1.6),
              to + const ui.Offset(0.8, 1.6),
            ]);
            body.addAll([from, to]);
            shine.addAll([
              from + const ui.Offset(-0.8, -0.9),
              to + const ui.Offset(-0.8, -0.9),
            ]);
          }
        }
        final color = pattern.palette[thread];
        void lines(List<ui.Offset> points, ui.Paint paint) {
          canvas.drawPoints(ui.PointMode.lines, points, paint);
        }

        lines(
          shadow,
          ui.Paint()
            ..strokeCap = ui.StrokeCap.round
            ..strokeWidth = crossCell * 0.36
            ..color = const ui.Color(0x38201018),
        );
        lines(
          body,
          ui.Paint()
            ..strokeCap = ui.StrokeCap.round
            ..strokeWidth = crossCell * 0.36
            ..color = color,
        );
        lines(
          shine,
          ui.Paint()
            ..strokeCap = ui.StrokeCap.round
            ..strokeWidth = crossCell * 0.1
            ..color = lighten(color, 0.5).withValues(alpha: 0.6),
        );
      }
    });
  }

  for (var cy = 0; cy < pattern.rows; cy++) {
    for (var cx = 0; cx < pattern.columns; cx++) {
      final thread = pattern.at(cx, cy);
      if (thread < 0) continue;
      pending.add((
        x: cx * crossCell,
        y: cy * crossCell,
        thread: thread,
        // 손으로 놓은 듯 살짝 어긋난다.
        tilt: (random.nextDouble() - 0.5) * crossCell * 0.14,
      ));
      if (pending.length == batch) flush();
    }
  }
  flush();
  return out;
}

/// 장면을 십자수로 바꾼다. 모양이 있는 것만 그려 칸으로 나눈 뒤 실 색을 입힌다.
Future<List<Stitch>> composeCrossStitch(SceneSpec scene, int seed) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  for (final stitch in composeScene(scene, seed, silhouette: true)) {
    stitch(canvas);
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    sceneSize.width.round(),
    sceneSize.height.round(),
  );
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  image.dispose();
  picture.dispose();
  final pattern = buildCrossPattern(
    data!.buffer.asUint8List(),
    sceneSize.width.round(),
    sceneSize.height.round(),
    seed,
  );
  return crossStitches(pattern, seed);
}
