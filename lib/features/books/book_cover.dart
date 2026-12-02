import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/story.dart';
import '../../widgets/paper_page.dart';
import '../../widgets/stud_line.dart';
import '../stitch/stitch_animation.dart';

enum BookKind {
  diary('일기책', Color(0xFF6F5872), Color(0xFF574459)),
  pictures('나의 그림책', Color(0xFFB4687A), Color(0xFF8E4E5F));

  const BookKind(this.title, this.cloth, this.spine);

  final String title;

  /// 천을 씌운 표지 색과 책등 색.
  final Color cloth;
  final Color spine;
}

/// 기록이 담긴 기간. 예: 2026, 2026–2027
String bookYears(List<DailyRecord> records) {
  if (records.isEmpty) return '첫 페이지를 기다리는 중';
  final first = records.first.date.year;
  final last = records.last.date.year;
  return first == last ? '$first' : '$first–$last';
}

/// 두꺼운 양장본. 화면 위에 둥둥 떠 있다가, 누르면 펼쳐진다.
class FloatingBook extends StatefulWidget {
  const FloatingBook({
    super.key,
    required this.kind,
    required this.records,
    required this.onOpen,
    this.phase = 0,
  });

  final BookKind kind;
  final List<DailyRecord> records;
  final VoidCallback onOpen;

  /// 두 권이 같은 박자로 떠다니지 않게 한다.
  final double phase;

  @override
  State<FloatingBook> createState() => _FloatingBookState();
}

class _FloatingBookState extends State<FloatingBook>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cover = ClosedBook(kind: widget.kind, records: widget.records);
    return Semantics(
      button: true,
      label: '${widget.kind.title} 펼쳐보기',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onOpen,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _float,
                child: cover,
                builder: (context, child) {
                  final t = (_float.value + widget.phase) * math.pi * 2;
                  final lift = math.sin(t);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0015)
                          ..translateByDouble(0, -10 - lift * 9, 0, 1)
                          ..rotateZ(math.sin(t + 1.1) * 0.035)
                          ..rotateY(-0.32 + math.sin(t * 0.5) * 0.06)
                          ..rotateX(0.08),
                        child: child,
                      ),
                      const SizedBox(height: 14),
                      // 책이 높이 뜰수록 그림자가 작고 옅어진다.
                      Transform.scale(
                        scale: 0.86 - lift * 0.1,
                        child: Container(
                          width: 120,
                          height: 14,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(60),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF393033)
                                    .withValues(alpha: 0.3 - lift * 0.08),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              Text(widget.kind.title, style: NCBookText.title),
              Text(
                '${widget.records.length}쪽 · ${bookYears(widget.records)}',
                style: NCBookText.small,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 닫힌 양장본: 천 표지, 오른쪽과 아래로 보이는 두툼한 종이 묶음.
class ClosedBook extends StatelessWidget {
  const ClosedBook({
    super.key,
    required this.kind,
    required this.records,
    this.width = 124,
  });

  final BookKind kind;
  final List<DailyRecord> records;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.3;
    final thick = width * 0.12 + math.min(records.length, 30) * 0.4;
    return SizedBox(
      width: width + thick,
      height: height + thick * 0.55,
      child: Stack(
        children: [
          // 뒤표지가 가장 뒤에 깔린다
          Positioned(
            left: thick,
            top: thick * 0.55,
            width: width,
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: kind.spine,
                borderRadius: BorderRadius.circular(5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40393033),
                    blurRadius: 6,
                    offset: Offset(2, 3),
                  ),
                ],
              ),
            ),
          ),
          // 두 표지 사이로 두툼한 종이 묶음(책배)이 보인다
          Positioned(
            left: thick * 0.15,
            top: thick * 0.1,
            width: width + thick * 0.7,
            height: height + thick * 0.3,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFF3EAD8),
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(4),
                ),
              ),
              child: CustomPaint(painter: _PageEdges()),
            ),
          ),
          // 앞표지
          Positioned(
            left: 0,
            top: 0,
            width: width,
            height: height,
            child: _Cover(kind: kind, records: records),
          ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.kind, required this.records});

  final BookKind kind;
  final List<DailyRecord> records;

  @override
  Widget build(BuildContext context) {
    final latest = records.lastOrNull?.page;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: kind.cloth,
        borderRadius: const BorderRadius.horizontal(
          left: Radius.circular(3),
          right: Radius.circular(6),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x50393033),
            blurRadius: 10,
            offset: Offset(3, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // 천의 결
          const Positioned.fill(child: CustomPaint(painter: _ClothWeave())),
          // 책등의 홈
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 14,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [kind.spine, kind.cloth.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          const Positioned(
            left: 13,
            top: 0,
            bottom: 0,
            width: 1.5,
            child: ColoredBox(color: Color(0x33000000)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 12, 12),
            child: Column(
              children: [
                // 금박 제목
                Text(
                  kind.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFF0D894),
                    shadows: [
                      Shadow(
                        color: Color(0x66000000),
                        offset: Offset(0, 1),
                        blurRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: kind == BookKind.pictures
                      ? Center(
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            color: const Color(0xFFF3EAD8),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: ClipRect(
                                child: FittedBox(
                                  fit: BoxFit.cover,
                                  alignment: Alignment.centerRight,
                                  child: SizedBox(
                                    width: 300,
                                    child: YarnPainting(
                                      scene: latest?.scene,
                                      seed: latest?.seed ?? 0,
                                      animate: false,
                                      label: '그림책 표지 그림',
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      : const Center(child: StudLine(count: 6)),
                ),
                const SizedBox(height: 8),
                Text(
                  bookYears(records),
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xCCF0D894),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PageEdges extends CustomPainter {
  const _PageEdges();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0x26806A50)
      ..strokeWidth = 0.8;
    for (var x = size.width - 2; x > size.width * 0.6; x -= 2.2) {
      canvas.drawLine(Offset(x, 2), Offset(x, size.height - 2), line);
    }
    for (var v = size.height - 2; v > size.height * 0.75; v -= 2.2) {
      canvas.drawLine(Offset(2, v), Offset(size.width - 2, v), line);
    }
  }

  @override
  bool shouldRepaint(covariant _PageEdges oldDelegate) => false;
}

class _ClothWeave extends CustomPainter {
  const _ClothWeave();

  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()
      ..color = const Color(0x14FFFFFF)
      ..strokeWidth = 1;
    final dark = Paint()
      ..color = const Color(0x12000000)
      ..strokeWidth = 1;
    for (var v = 0.0; v < size.height; v += 3) {
      canvas.drawLine(
        Offset(0, v),
        Offset(size.width, v),
        v % 6 == 0 ? light : dark,
      );
    }
    for (var x = 0.0; x < size.width; x += 4) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), dark);
    }
  }

  @override
  bool shouldRepaint(covariant _ClothWeave oldDelegate) => false;
}

/// 책을 펼치는 장면: 표지가 넘어가고 종이가 촤르르 넘어간 뒤 그림이 나타난다.
class BookOpeningRoute<T> extends PageRouteBuilder<T> {
  BookOpeningRoute({required this.kind, required WidgetBuilder builder})
    : super(
        transitionDuration: duration,
        reverseTransitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, secondary) => builder(context),
      );

  static const duration = Duration(milliseconds: 1700);

  final BookKind kind;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final instant = MediaQuery.disableAnimationsOf(context);
    if (instant || animation.status == AnimationStatus.reverse) {
      return FadeTransition(opacity: animation, child: child);
    }
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = animation.value;
        final reveal = ((t - 0.82) / 0.18).clamp(0.0, 1.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            Opacity(opacity: reveal, child: child),
            if (reveal < 1)
              IgnorePointer(
                child: Opacity(
                  opacity: 1 - reveal,
                  child: ColoredBox(
                    color: const Color(0xFFDCE8E5),
                    child: Center(
                      child: _Riffle(kind: kind, progress: t),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Riffle extends StatelessWidget {
  const _Riffle({required this.kind, required this.progress});

  static const sheets = 14;

  final BookKind kind;
  final double progress;

  /// [start] 부터 [length] 동안 0→1.
  double _span(double start, double length) =>
      Curves.easeInOut.transform(((progress - start) / length).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final grow = Curves.easeOutCubic.transform(
      (progress / 0.25).clamp(0.0, 1.0),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(box.maxWidth - 40, 760.0);
        final half = width / 2;
        final height = math.min(half * 1.3, box.maxHeight - 80);
        Widget sheet(
          double angle, {
          required Widget front,
          required Widget back,
        }) {
          final turned = angle > math.pi / 2;
          return Positioned(
            left: half,
            top: 0,
            width: half,
            height: height,
            child: Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0011)
                ..rotateY(-angle),
              child: turned
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(math.pi),
                      child: back,
                    )
                  : front,
            ),
          );
        }

        const paper = DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xFFF7F0E2),
            border: Border(left: BorderSide(color: Color(0x22806A50))),
          ),
          child: CustomPaint(painter: _SheetLines()),
        );
        final cover = DecoratedBox(
          decoration: BoxDecoration(
            color: kind.cloth,
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(6),
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(child: CustomPaint(painter: _ClothWeave())),
              Center(
                child: Text(
                  kind.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFF0D894),
                  ),
                ),
              ),
            ],
          ),
        );
        final lining = ColoredBox(color: kind.spine);

        return Transform.scale(
          scale: 0.7 + grow * 0.3,
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 펼쳐진 뒤의 두 쪽
                Positioned(
                  left: 0,
                  top: 0,
                  width: half,
                  height: height,
                  child: Opacity(opacity: _span(0.1, 0.15), child: paper),
                ),
                Positioned(
                  left: half,
                  top: 0,
                  width: half,
                  height: height,
                  child: paper,
                ),
                sheet(_span(0.12, 0.26) * math.pi, front: cover, back: lining),
                for (var i = 0; i < sheets; i++)
                  sheet(
                    _span(0.32 + i * 0.03, 0.16) * math.pi,
                    front: paper,
                    back: paper,
                  ),
                // 접힌 곳의 그늘
                Positioned(
                  left: half - 10,
                  top: 0,
                  width: 20,
                  height: height,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0x00302018),
                          Color(0x44302018),
                          Color(0x00302018),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SheetLines extends CustomPainter {
  const _SheetLines();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0x12594B45)
      ..strokeWidth = 1;
    for (var v = 40.0; v < size.height - 20; v += 22) {
      canvas.drawLine(Offset(18, v), Offset(size.width - 18, v), line);
    }
  }

  @override
  bool shouldRepaint(covariant _SheetLines oldDelegate) => false;
}
