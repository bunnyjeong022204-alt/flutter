import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show setEquals;
import 'package:material_ui/material_ui.dart';

import '../../models/volume.dart';
import '../stitch/palette.dart';
import '../stitch/yarn.dart';

/// 정원문에 자라는 뜨개 장식. 다이어리 한 권의 날마다 장식 자리가 하나씩 있고,
/// 그 날짜에 기록이 있으면 그 자리에 줄기·잎·꽃이 돋는다.
///
/// 자리는 첫날부터 왼쪽·오른쪽 기둥을 번갈아 아래에서 위로 오르고, 기둥 끝에서
/// 문짝 위 아치를 따라 가운데로 모인다. 기간이 길수록 자리가 많아 장식이 작아진다.
/// 실사 철문 사진은 그대로 두고 그 위에만 그린다.
class GateBlooms {
  const GateBlooms({
    required this.volume,
    required this.grown,
    this.fresh = const {},
    this.growth = 1,
  });

  final DiaryVolume volume;

  /// 장식이 있는 날(권의 몇 번째 날인지, 0부터).
  final Set<int> grown;

  /// [grown] 중 이번에 처음 자라는 날. [growth] 만큼 자라 보인다.
  final Set<int> fresh;
  final double growth;

  /// 정원문 설계 좌표(673×649)에서 장식이 놓이는 길. 왼쪽 기둥을 타고 올라 아치를 따라 가운데로.
  /// 오른쪽은 좌우를 뒤집어 쓴다.
  static const _post = [Offset(13, 634), Offset(13, 152)];
  static const _arch = [
    Offset(30, 148),
    Offset(80, 152),
    Offset(128, 138),
    Offset(172, 104),
    Offset(214, 66),
    Offset(258, 36),
    Offset(300, 18),
    Offset(326, 12),
  ];
  static const _width = 673.0;

  /// 같은 장식을 다시 그리지 않도록 날마다 한 번 그려 둔다.
  static final _cache = <String, ui.Picture>{};

  /// [piece] 0: 왼쪽 기둥, 1: 왼쪽 문짝, 2: 오른쪽 문짝, 3: 오른쪽 기둥.
  void paint(Canvas canvas, int piece, double pieceLeft) {
    final days = volume.days;
    for (final day in grown) {
      if (day < 0 || day >= days) continue;
      final slot = _slot(day, days);
      if (slot.piece != piece) continue;
      final picture = _cache.putIfAbsent(
        '${volume.number}/${volume.start}/$days/$day',
        () => _draw(slot, day),
      );
      canvas.save();
      canvas.translate(-pieceLeft, 0);
      if (fresh.contains(day)) {
        final g = Curves.easeOutBack.transform(growth.clamp(0.0, 1.0));
        canvas
          ..translate(slot.at.dx, slot.at.dy)
          ..scale(math.max(g, 0.001))
          ..translate(-slot.at.dx, -slot.at.dy);
      }
      canvas.drawPicture(picture);
      canvas.restore();
    }
  }

  /// 날 수가 많을수록 장식이 작아진다.
  static double _size(int days) => math.sqrt(30 / days).clamp(0.5, 1.25);

  static _Slot _slot(int day, int days) {
    final right = day.isOdd;
    final perSide = (days + 1) ~/ 2;
    final j = day ~/ 2;
    final u0 = j / perSide;
    final u1 = (j + 1) / perSide;
    final mid = _along((u0 + u1) / 2);
    Offset flip(Offset p) => right ? Offset(_width - p.dx, p.dy) : p;
    final stem = [for (var k = 0; k <= 6; k++) _along(u0 + (u1 - u0) * k / 6)];
    final piece = mid.onPost ? (right ? 3 : 0) : (right ? 2 : 1);
    return _Slot(
      piece: piece,
      at: flip(mid.at),
      angle: right ? math.pi - mid.angle : mid.angle,
      stem: [for (final p in stem) flip(p.at)],
      kind: j % 3,
    );
  }

  static final _postLength = (_post[1] - _post[0]).distance;
  static final _archLength = () {
    var total = 0.0;
    for (var i = 1; i < _arch.length; i++) {
      total += (_arch[i] - _arch[i - 1]).distance;
    }
    return total;
  }();

  /// 길 전체를 0~1로 보고 [u] 위치의 점과 진행 방향.
  static ({Offset at, double angle, bool onPost}) _along(double u) {
    final total = _postLength + _archLength;
    var d = u.clamp(0.0, 1.0) * total;
    if (d <= _postLength) {
      final at = Offset.lerp(_post[0], _post[1], d / _postLength)!;
      return (at: at, angle: -math.pi / 2, onPost: true);
    }
    d -= _postLength;
    for (var i = 1; i < _arch.length; i++) {
      final a = _arch[i - 1];
      final b = _arch[i];
      final length = (b - a).distance;
      if (d <= length || i == _arch.length - 1) {
        final t = (d / length).clamp(0.0, 1.0);
        return (
          at: Offset.lerp(a, b, t)!,
          angle: (b - a).direction,
          onPost: false,
        );
      }
      d -= length;
    }
    return (at: _arch.last, angle: 0, onPost: false);
  }

  ui.Picture _draw(_Slot slot, int day) {
    final y = Yarn(volume.number * 100003 + day * 7919 + 11);
    final s = _size(volume.days);

    // 그 날 몫의 줄기. 이웃한 날이 있으면 이어져 한 줄기 덩굴이 된다.
    final wave = [
      for (var k = 0; k < slot.stem.length; k++)
        slot.stem[k] +
            Offset.fromDirection(
              slot.angle + math.pi / 2,
              math.sin(k / (slot.stem.length - 1) * math.pi * 2 + day) *
                  3.2 *
                  s,
            ),
    ];
    y.cord(smooth(wave), y.pick(Wool.leaves), 5.6 * s);

    // 잎 한 쌍
    final leafColor = y.pick([...Wool.leaves, ...Wool.youngLeaf]);
    for (final side in const [-1.0, 1.0]) {
      y.place(slot.at, s * 0.9, () {
        y.leaf(Offset.zero, slot.angle + side * 1.05, 34, leafColor, fat: 0.36);
      });
    }

    // 꽃: 뜨개 꽃, 돌돌 만 장미, 꽃봉오리를 번갈아.
    final bloomAt =
        slot.at + Offset.fromDirection(slot.angle - math.pi / 2, 2 * s);
    switch (slot.kind) {
      case 0:
        y.place(bloomAt, s * 1.0, () {
          y.flower(
            Offset.zero,
            24,
            y.pick(Wool.flowers),
            Wool.butter,
            petals: 5 + day % 2,
          );
        });
      case 1:
        y.place(bloomAt, s * 1.05, () {
          y.rosette(
            Offset.zero,
            15,
            y.pick(const [Wool.rose, Wool.blush, Wool.berry, Wool.lilac]),
          );
        });
      default:
        y.place(bloomAt, s * 1.0, () {
          for (var i = 0; i < 3; i++) {
            y.knot(
              polar(i / 3 * math.pi * 2 + day, 7),
              6,
              y.pick(Wool.flowers),
            );
          }
        });
    }

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final stitch in y.stitches) {
      stitch(canvas);
    }
    return recorder.endRecording();
  }
}

class _Slot {
  const _Slot({
    required this.piece,
    required this.at,
    required this.angle,
    required this.stem,
    required this.kind,
  });

  final int piece;
  final Offset at;
  final double angle;
  final List<Offset> stem;
  final int kind;
}

/// 대문 조각 하나에 얹히는 장식. 조각과 함께 움직인다.
class GateBloomPainter extends CustomPainter {
  GateBloomPainter({
    required this.blooms,
    required this.piece,
    required this.pieceLeft,
    required this.scale,
  });

  final GateBlooms blooms;
  final int piece;
  final double pieceLeft;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(scale);
    blooms.paint(canvas, piece, pieceLeft);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GateBloomPainter old) =>
      old.scale != scale ||
      old.piece != piece ||
      old.blooms.volume.number != blooms.volume.number ||
      old.blooms.volume.start != blooms.volume.start ||
      old.blooms.volume.period != blooms.volume.period ||
      old.blooms.growth != blooms.growth ||
      !setEquals(old.blooms.grown, blooms.grown) ||
      !setEquals(old.blooms.fresh, blooms.fresh);
}
