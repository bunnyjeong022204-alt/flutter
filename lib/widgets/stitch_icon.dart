import 'package:flutter/material.dart';

import '../app/theme/theme.dart';

/// 십자수(× 픽셀) 아이콘 종류. 모든 아이콘은 이 스타일로 통일한다.
enum NCStitch { heart, star, sparkle, note, ribbon, key, telephone, rabbit, ticket, clip }

const _patterns = <NCStitch, List<String>>{
  NCStitch.heart: ['.XX.XX.', 'XXXXXXX', 'XXXXXXX', '.XXXXX.', '..XXX..', '...X...'],
  NCStitch.star: ['...X...', '..XXX..', 'XXXXXXX', '.XXXXX.', '..XXX..', '.X...X.'],
  NCStitch.sparkle: ['...X...', '..XXX..', '.XXXXX.', '..XXX..', '...X...'],
  NCStitch.note: ['...XXX.', '...X.X.', '...X.X.', '.XXX.X.', 'XXXXXX.', '.XX.XX.'],
  NCStitch.ribbon: ['XX...XX', 'X.X.X.X', '.XXXXX.', 'X.X.X.X', '.X...X.', 'X.....X'],
  NCStitch.key: ['.XXX...', 'X...X..', '.XXX...', '..X....', '..XXX..', '..X....', '..XX...'],
  NCStitch.telephone: ['.XXXXX.', 'XX...XX', '..XXX..', '.XXXXX.', 'XX.X.XX', 'XXXXXXX'],
  NCStitch.rabbit: ['X..X...', 'X..X...', '.XX....', 'XXXX...', 'XXXXXX.', '.XXXXXX', '..X..X.'],
  NCStitch.ticket: ['XXXXXXX', 'X.....X', '.X...X.', '.X...X.', 'X.....X', 'XXXXXXX'],
  NCStitch.clip: ['..XXX..', '.X...X.', '.X.X.X.', '.X.X.X.', '.X.X.X.', '...X...'],
};

/// 십자수 아이콘. 칸마다 실 두 가닥을 ×로 겹치고, 아래에 옅은 그림자를 깐다.
class NCStitchIcon extends StatelessWidget {
  const NCStitchIcon(this.icon, {super.key, this.size = 32, this.color = NCColors.inkBlack, this.progress = 1});

  final NCStitch icon;
  final double size;
  final Color color;

  /// 0~1. 1보다 작으면 앞에서부터 그 비율만큼만 수놓는다 (한 땀씩 채우는 애니메이션용).
  final double progress;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: NCStitchPainter(pattern: _patterns[icon]!, color: color, progress: progress),
    );
  }
}

/// 임의의 패턴('X'/'.' 문자열 목록)을 수놓는 페인터. 십자수 달력 등에서도 재사용한다.
class NCStitchPainter extends CustomPainter {
  NCStitchPainter({required this.pattern, required this.color, this.progress = 1});

  final List<String> pattern;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final cols = pattern.fold<int>(0, (m, r) => r.length > m ? r.length : m);
    final cell = size.shortestSide / (cols > pattern.length ? cols : pattern.length);
    final ox = (size.width - cols * cell) / 2, oy = (size.height - pattern.length * cell) / 2;
    final cells = <Offset>[];
    for (var y = 0; y < pattern.length; y++) {
      for (var x = 0; x < pattern[y].length; x++) {
        if (pattern[y][x] == 'X') cells.add(Offset(ox + x * cell + cell / 2, oy + y * cell + cell / 2));
      }
    }
    // 각 칸은 '/' 한 땀 + '\' 한 땀 = 2단계
    final steps = (cells.length * 2 * progress.clamp(0.0, 1.0)).floor();
    final d = cell * .32;
    final shadow = Paint()
      ..color = Colors.black.withAlpha(40)
      ..strokeWidth = cell * .24
      ..strokeCap = StrokeCap.round;
    final thread = Paint()
      ..color = color
      ..strokeWidth = cell * .2
      ..strokeCap = StrokeCap.round;
    final shine = Paint()
      ..color = Colors.white.withAlpha(60)
      ..strokeWidth = cell * .06
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < steps; i++) {
      final c = cells[i ~/ 2];
      final a = i.isEven ? c + Offset(-d, d) : c + Offset(-d, -d);
      final b = i.isEven ? c + Offset(d, -d) : c + Offset(d, d);
      const sh = Offset(.4, .6);
      canvas.drawLine(a + sh, b + sh, shadow);
      canvas.drawLine(a, b, thread);
      canvas.drawLine(a + const Offset(-.3, -.3), b + const Offset(-.3, -.3), shine);
    }
  }

  @override
  bool shouldRepaint(covariant NCStitchPainter old) =>
      old.pattern != pattern || old.color != color || old.progress != progress;
}
