import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/typography.dart';
import '../../models/story.dart';

/// 일지 한 쪽: 줄 노트 위에 날짜, (AI 정리글이면) 제목, 글. 사진이 있으면 글이 사진 둘레를
/// 피해 흐르고, 형광펜은 글 아래에, 손글씨는 글 위에 그린다.
///
/// 모든 좌표는 종이 너비를 1로 잰 값([JournalLayout])이라 화면 크기가 달라도 같은 모양이다.
class JournalSheet extends StatelessWidget {
  const JournalSheet({
    super.key,
    required this.date,
    required this.text,
    required this.layout,
    this.title,
    this.photos = const {},
    this.number,
    this.liveStroke,
    this.photoOverlay,
    this.framed = true,
    this.showDate = true,
    this.top = defaultTop,
    this.minHeight = minAspect,
  });

  /// 종이 위쪽 여백, 줄 간격, 좌우 여백, 글자 크기(모두 종이 너비 기준).
  static const defaultTop = 0.17;
  static const lineHeight = 0.074;
  static const margin = 0.07;
  static const fontSize = 0.041;
  static const minAspect = 1.38;

  final String date;
  final String? title;
  final String text;
  final JournalLayout layout;

  /// 사진 이름 → 바이트. [layout] 의 사진 가운데 여기 있는 것만 그린다.
  final Map<String, Uint8List> photos;
  final int? number;

  /// 그리는 중인 획. 손을 떼기 전에도 보이게 한다.
  final InkStroke? liveStroke;

  /// 편집 화면이 사진 위에 손잡이를 얹을 때 쓴다. 종이 너비를 받는다.
  final Widget Function(double width)? photoOverlay;

  /// false 면 종이 테두리·그림자 없이 그린다. 날짜·그림과 한 장으로 이어 붙일 때 쓴다.
  final bool framed;

  /// false 면 위쪽 날짜를 쓰지 않는다(날짜를 그림 위에 따로 둘 때). 줄과 글의 자리는 그대로라
  /// 저장해 둔 사진·손글씨 자리가 어긋나지 않는다.
  final bool showDate;

  /// 첫 줄이 놓이는 높이(종이 너비 기준). 날짜를 종이 밖에 둘 때는 줄인다.
  final double top;

  /// 글이 짧아도 지킬 종이의 최소 높이(너비 기준). 빈 줄이 길게 늘어나지 않게 줄일 수 있다.
  final double minHeight;

  static const paperColor = Color(0xFFFFFDF8);

  /// 다이어리 한 쪽의 종이: 미색 바탕, 얇은 테두리, 옅은 그림자.
  static final paperDecoration = BoxDecoration(
    color: paperColor,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: NCColors.botEdge),
    boxShadow: const [
      BoxShadow(color: Color(0x244A3A28), blurRadius: 12, offset: Offset(0, 5)),
    ],
  );

  /// 쪽 위의 날짜 글자. [width] 는 종이 너비.
  static TextStyle dateStyle(double width) => TextStyle(
    fontFamily: NCFonts.chat,
    fontSize: 0.032 * width,
    color: NCColors.mutedInk,
  );

  /// 글 배치 결과로 정해지는 종이 높이(너비 기준 비율).
  static double heightFor(
    double width,
    String? title,
    String text,
    JournalLayout layout, {
    double top = defaultTop,
    double minHeight = minAspect,
  }) => _Flow.compute(width, title, text, layout, top, minHeight).height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final flow = _Flow.compute(w, title, text, layout, top, minHeight);
        final h = flow.height * w;
        final strokes = [...layout.strokes, ?liveStroke];
        return SizedBox(
          width: w,
          height: h,
          child: DecoratedBox(
            decoration: framed
                ? paperDecoration
                // 바깥 종이가 바탕과 테두리를 그린다. 여기서 칠하면 테두리를 덮는다.
                : const BoxDecoration(),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(framed ? 10 : 0),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RulesPainter(flow.lines, flow.top),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: InkPainter(strokes, highlighter: true),
                    ),
                  ),
                  for (final p in layout.photos)
                    if (photos[p.id] case final bytes?)
                      PhotoSticker(placement: p, photo: bytes, width: w),
                  if (showDate)
                    Positioned(
                      left: margin * w,
                      top: 0.045 * w,
                      child: Text(date, style: dateStyle(w)),
                    ),
                  // 화면 읽기는 줄 조각이 아니라 글 전체를 한 번에 읽는다.
                  Positioned.fill(
                    child: Semantics(
                      container: true,
                      label: [?title, text].join(' '),
                      child: const SizedBox.expand(),
                    ),
                  ),
                  for (final run in flow.runs)
                    Positioned(
                      left: run.x * w,
                      top: run.y * w,
                      child: ExcludeSemantics(
                        child: Text(
                          run.text,
                          softWrap: false,
                          textScaler: TextScaler.noScaling,
                          style: run.bold ? flow.titleStyle : flow.bodyStyle,
                        ),
                      ),
                    ),
                  if (number != null)
                    Positioned(
                      right: margin * w,
                      bottom: 0.03 * w,
                      child: Text(
                        '— $number —',
                        style: TextStyle(
                          fontFamily: NCFonts.chat,
                          fontSize: 0.028 * w,
                          color: NCColors.mutedInk,
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: InkPainter(strokes, highlighter: false),
                      ),
                    ),
                  ),
                  if (photoOverlay != null && layout.photos.isNotEmpty)
                    photoOverlay!(w),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 한 줄에 놓인 글 조각. 좌표는 종이 너비 기준.
class _Run {
  const _Run(this.text, this.x, this.y, {this.bold = false});

  final String text;
  final double x;
  final double y;
  final bool bold;
}

/// 글을 줄마다 사진을 피해 배치한다.
class _Flow {
  _Flow(
    this.runs,
    this.lines,
    this.top,
    this.height,
    this.bodyStyle,
    this.titleStyle,
  );

  final List<_Run> runs;
  final int lines;
  final double top;
  final double height;
  final TextStyle bodyStyle;
  final TextStyle titleStyle;

  static final _widths = <String, double>{};

  static double _measure(String ch, TextStyle style) {
    final key = '${style.fontWeight?.value}|${style.fontSize}|$ch';
    return _widths.putIfAbsent(key, () {
      final painter = TextPainter(
        text: TextSpan(text: ch, style: style),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    });
  }

  /// 이 줄 높이에서 사진이 가리는 가로 구간. 회전한 사진의 네 모서리로 잰다.
  static (double, double)? _blocked(PhotoPlacement p, double y0, double y1) {
    final cx = p.x + p.width / 2, cy = p.y + p.height / 2;
    final c = math.cos(p.rotation), s = math.sin(p.rotation);
    final corners = [
      for (final (dx, dy) in [(-1, -1), (1, -1), (1, 1), (-1, 1)])
        (
          cx + dx * p.width / 2 * c - dy * p.height / 2 * s,
          cy + dx * p.width / 2 * s + dy * p.height / 2 * c,
        ),
    ];
    double? lo, hi;
    for (var i = 0; i < 4; i++) {
      final (ax, ay) = corners[i];
      final (bx, by) = corners[(i + 1) % 4];
      for (final y in [y0, (y0 + y1) / 2, y1]) {
        if ((y - ay) * (y - by) > 0 || ay == by) continue;
        final x = ax + (bx - ax) * (y - ay) / (by - ay);
        lo = lo == null ? x : math.min(lo, x);
        hi = hi == null ? x : math.max(hi, x);
      }
      // 모서리가 줄 안에 들어오면 그 점도 가린다.
      if (ay >= y0 && ay <= y1) {
        lo = lo == null ? ax : math.min(lo, ax);
        hi = hi == null ? ax : math.max(hi, ax);
      }
    }
    if (lo == null || hi == null) return null;
    const pad = 0.022;
    return (lo - pad, hi + pad);
  }

  static _Flow compute(
    double width,
    String? title,
    String text,
    JournalLayout layout,
    double top,
    double minHeight,
  ) {
    final size = JournalSheet.fontSize * width;
    final body = TextStyle(
      fontFamily: NCFonts.chat,
      fontSize: size,
      height: 1.2,
      color: const Color(0xFF2A2522),
    );
    final heading = body.copyWith(
      fontWeight: FontWeight.w700,
      fontSize: size * 1.12,
    );
    final runs = <_Run>[];
    const lh = JournalSheet.lineHeight;
    final placed = layout.photos;
    var line = 0;

    void flow(String content, TextStyle style, {bool bold = false}) {
      final chars = [for (final r in content.runes) String.fromCharCode(r)];
      var i = 0;
      var guard = 0;
      while (i < chars.length && guard++ < 400) {
        final y = top + line * lh;
        var segments = <(double, double)>[
          (JournalSheet.margin, 1 - JournalSheet.margin),
        ];
        for (final photo in placed) {
          final b = _blocked(photo, y + lh * 0.05, y + lh * 0.95);
          if (b != null) {
            segments = [
              for (final (a, z) in segments) ...[
                if (b.$1 > a) (a, math.min(z, b.$1)),
                if (b.$2 < z) (math.max(a, b.$2), z),
              ],
            ];
          }
        }
        segments = [
          for (final sg in segments)
            if ((sg.$2 - sg.$1) * width >= size * 2.2) sg,
        ];
        var newline = false;
        for (final (a, z) in segments) {
          // 줄 첫머리의 빈칸은 건너뛴다.
          while (i < chars.length && chars[i] == ' ') {
            i++;
          }
          var x = a * width;
          final buffer = StringBuffer();
          final start = x;
          while (i < chars.length) {
            final ch = chars[i];
            if (ch == '\n') {
              i++;
              newline = true;
              break;
            }
            // 낱말 첫 글자에서 낱말 전체가 이 줄에 들어가는지 본다. 안 들어가면 다음 줄로
            // 넘긴다(낱말을 쪼개지 않는다). 한 줄보다 긴 낱말만 글자 단위로 나눈다.
            if (buffer.isNotEmpty && (i == 0 || chars[i - 1] == ' ')) {
              var wordWidth = 0.0;
              for (var k = i; k < chars.length; k++) {
                if (chars[k] == ' ' || chars[k] == '\n') break;
                wordWidth += _measure(chars[k], style);
              }
              if (x + wordWidth > z * width && wordWidth <= (z - a) * width) {
                break;
              }
            }
            final w = _measure(ch, style);
            if (x + w > z * width) break;
            buffer.write(ch);
            x += w;
            i++;
          }
          if (buffer.isNotEmpty) {
            runs.add(
              _Run(
                buffer.toString(),
                start / width,
                y + (lh - size * 1.2 / width) / 2 - 0.004,
                bold: bold,
              ),
            );
          }
          if (newline || i >= chars.length) break;
        }
        line++;
      }
    }

    if (title != null && title.trim().isNotEmpty) {
      flow(title.trim(), heading, bold: true);
    }
    flow(text.trim(), body);

    final textBottom = top + line * lh + 0.08;
    final photoBottom = [
      0.0,
      for (final p in placed) p.y + p.height + 0.06,
    ].reduce(math.max);
    final height = [minHeight, textBottom, photoBottom].reduce(math.max);
    return _Flow(
      runs,
      ((height - top) / lh).ceil(),
      top,
      height,
      body,
      heading,
    );
  }
}

class _RulesPainter extends CustomPainter {
  const _RulesPainter(this.lines, this.top);

  final int lines;
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final rule = Paint()
      ..color = const Color(0xFFE6DCCB)
      ..strokeWidth = 1;
    for (var i = 1; i <= lines; i++) {
      final y = (top + i * JournalSheet.lineHeight) * w;
      if (y > size.height - 4) break;
      canvas.drawLine(Offset(0, y), Offset(w, y), rule);
    }
  }

  @override
  bool shouldRepaint(_RulesPainter old) => old.lines != lines || old.top != top;
}

/// 손글씨 펜 또는 형광펜 획들.
class InkPainter extends CustomPainter {
  const InkPainter(
    this.strokes, {
    required this.highlighter,
    this.multiply = false,
  });

  final List<InkStroke> strokes;
  final bool highlighter;

  /// 아래 글자·그림 위에 곱하기로 칠해 글자가 흐려지지 않게 한다(쪽 전체 꾸밈).
  final bool multiply;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    for (final s in strokes) {
      if (s.highlighter != highlighter || s.points.isEmpty) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = highlighter ? StrokeCap.butt : StrokeCap.round
        ..strokeWidth = s.size * w
        ..color = Color(s.color).withValues(alpha: highlighter ? 0.45 : 1);
      if (multiply) paint.blendMode = BlendMode.multiply;
      final pts = [for (final p in s.points) Offset(p.x * w, p.y * w)];
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      if (pts.length < 3) {
        path.lineTo(pts.last.dx + 0.01, pts.last.dy);
      } else {
        for (var i = 1; i < pts.length - 1; i++) {
          final mid = (pts[i] + pts[i + 1]) / 2;
          path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
        }
        path.lineTo(pts.last.dx, pts.last.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(InkPainter old) =>
      old.strokes != strokes ||
      old.strokes.length != strokes.length ||
      old.multiply != multiply;
}

/// 그림 위에 얹는 손글씨·형광펜 층. 형광펜을 먼저, 펜을 위에 그린다.
/// 좌표는 이 층의 너비를 1로 잰 값이다.
class InkLayer extends StatelessWidget {
  const InkLayer({super.key, required this.strokes});

  final List<InkStroke> strokes;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: InkPainter(strokes, highlighter: true)),
          CustomPaint(painter: InkPainter(strokes, highlighter: false)),
        ],
      ),
    );
  }
}

/// 종이·그림 위에 붙인 사진 한 장. 흰 테두리와 옅은 그림자가 있는 스티커 모양이다.
/// [width] 는 놓이는 곳(종이 또는 그림 칸)의 너비, 자리는 [placement] 를 그 너비로 잰다.
class PhotoSticker extends StatelessWidget {
  const PhotoSticker({
    super.key,
    required this.placement,
    required this.photo,
    required this.width,
  });

  final PhotoPlacement placement;
  final Uint8List photo;
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = placement;
    return Positioned(
      left: p.x * width,
      top: p.y * width,
      width: p.width * width,
      height: p.height * width,
      child: Transform.rotate(
        angle: p.rotation,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Color(0x33302018),
                blurRadius: 6,
                offset: Offset(1, 3),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(width * 0.008),
            child: Image.memory(
              photo,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              semanticLabel: '붙인 사진',
            ),
          ),
        ),
      ),
    );
  }
}

/// 그림 위의 꾸밈 전체: 사진 스티커, 형광펜, 펜 순서로 얹는다. 그림 자체는 건드리지 않는다.
class PictureDecorLayer extends StatelessWidget {
  const PictureDecorLayer({
    super.key,
    required this.decor,
    this.photos = const {},
    this.liveStroke,
  });

  final JournalLayout decor;
  final Map<String, Uint8List> photos;
  final InkStroke? liveStroke;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final strokes = [...decor.strokes, ?liveStroke];
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.hardEdge,
            children: [
              for (final p in decor.photos)
                if (photos[p.id] case final bytes?)
                  PhotoSticker(placement: p, photo: bytes, width: w),
              CustomPaint(painter: InkPainter(strokes, highlighter: true)),
              CustomPaint(painter: InkPainter(strokes, highlighter: false)),
            ],
          );
        },
      ),
    );
  }
}
