import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/look_scope.dart';
import '../../models/look.dart';
import '../../models/story.dart';

export '../../models/look.dart' show BookKind;
import '../../services/library.dart';
import '../../widgets/paper_page.dart';

/// 다이어리 표지는 날짜마다 글과 그림이 한 쪽에 담기는 한 권이다(2026-12-04 사용자 요청으로
/// 일지·그림 두 권을 합쳤다). 커버 사진은 설정에서 고른다([BookKind], [Library.diaryCover]).
/// 다이어리 설정에서 정한 이름. 내부 식별자는 [BookKind] 그대로다.
String viewLabel(Library library, BookKind kind) => library.diaryLabel;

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
    required this.label,
    required this.records,
    required this.onOpen,
    this.phase = 0,
    this.coverHeight = photoHeight,
  });

  final BookKind kind;

  /// 화면에 보이는 이름(설정에서 바꿀 수 있다).
  final String label;
  final List<DailyRecord> records;

  /// 책을 펼친다. 돌려준 일이 끝날 때까지 다시 눌러도 또 펼치지 않는다.
  final Future<void> Function() onOpen;

  /// 두 권이 같은 박자로 떠다니지 않게 한다.
  final double phase;

  /// 표지 사진이 놓이는 높이. 두 권의 제목이 같은 줄에 오도록 같게 둔다.
  static const photoHeight = 200.0;

  /// 이 책의 표지 사진 칸 높이. 위아래로 쌓을 때는 조금 작게 둔다.
  final double coverHeight;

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

  bool _opening = false;

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    try {
      await widget.onOpen();
    } finally {
      if (mounted) _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cover = _PhotoCover(kind: widget.kind, height: widget.coverHeight);
    return Semantics(
      button: true,
      label: '${widget.label} 펼쳐보기',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _open,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _float,
                child: cover,
                builder: (context, child) {
                  // 사진에 이미 원근이 있어 비틀지 않고, 천천히 오르내리며 살짝만 기운다.
                  final t = (_float.value + widget.phase) * math.pi * 2;
                  final lift = math.sin(t);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.translate(
                        offset: Offset(0, -6 - lift * 6),
                        child: Transform.rotate(
                          angle: math.sin(t + 1.1) * 0.02,
                          child: child,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // 책이 높이 뜰수록 그림자가 작고 옅어진다.
                      Transform.scale(
                        scale: 0.9 - lift * 0.08,
                        child: Container(
                          width: 110,
                          height: 12,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(60),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF393033)
                                    .withValues(alpha: 0.26 - lift * 0.06),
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
              const SizedBox(height: 12),
              Text(
                widget.label,
                style: NCBookText.title,
                textAlign: TextAlign.center,
              ),
              Text(
                '${widget.records.length}쪽 · ${bookYears(widget.records)}',
                style: NCBookText.small,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 실물 다이어리 사진 표지. 비율을 지키며 같은 높이의 칸에 놓고,
/// 두 권이 같은 바닥선에 서도록 아래쪽 가운데에 맞춘다(그림자가 책 바로 아래에 온다).
class _PhotoCover extends StatelessWidget {
  const _PhotoCover({required this.kind, required this.height});

  final BookKind kind;
  final double height;

  @override
  Widget build(BuildContext context) {
    // 설정에서 올린 커버 사진이 있으면 그 사진을 쓴다.
    final custom = LookScope.imageOf(context, LookSlot.cover);
    final aspect = custom?.aspect ?? kind.photoAspect;
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(box.maxWidth, height * aspect);
        return SizedBox(
          width: box.maxWidth.isFinite ? box.maxWidth : width,
          height: height,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: width,
              height: width / aspect,
              child: custom == null
                  ? Image.asset(
                      kind.photo,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        custom.bytes,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.medium,
                        excludeFromSemantics: true,
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}

/// 책을 펼치는 장면: 표지가 넘어가고 종이가 촤르르 넘어간 뒤 그림이 나타난다.
class BookOpeningRoute<T> extends PageRouteBuilder<T> {
  BookOpeningRoute({
    required this.kind,
    required this.label,
    required WidgetBuilder builder,
  }) : super(
         transitionDuration: duration,
         reverseTransitionDuration: const Duration(milliseconds: 350),
         pageBuilder: (context, animation, secondary) => builder(context),
       );

  static const duration = Duration(milliseconds: 1400);

  final BookKind kind;
  final String label;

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
        // 내 책 화면 위로 바탕이 천천히 깔리고(처음 12%), 끝에서 펼친 책이 떠오른다.
        final backdrop = Curves.easeOut.transform((t / 0.12).clamp(0.0, 1.0));
        final reveal = Curves.easeInOut.transform(
          ((t - 0.8) / 0.2).clamp(0.0, 1.0),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            // 바탕이 내 책 화면을 다 덮은 뒤부터 펼친 책 화면을 그 아래에 깔아 둔다.
            // 끝에서는 위의 장면만 옅어지므로 뒤의 내 책 화면이 비쳐 보이지 않고,
            // 펼친 책이 마지막 한 프레임에 갑자기 나타나지도 않는다.
            Opacity(opacity: backdrop >= 1 ? 1 : 0, child: child),
            if (reveal < 1)
              IgnorePointer(
                child: Opacity(
                  opacity: 1 - reveal,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Opacity(
                        opacity: backdrop,
                        child: const ColoredBox(color: Color(0xFFDCE8E5)),
                      ),
                      Center(
                        child: _Riffle(kind: kind, label: label, progress: t),
                      ),
                    ],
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
  const _Riffle({
    required this.kind,
    required this.label,
    required this.progress,
  });

  static const sheets = 14;

  final BookKind kind;
  final String label;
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
        // 넘어가는 앞표지는 표지 사진의 가죽 결을 그대로 쓴다.
        final cover = DecoratedBox(
          decoration: BoxDecoration(
            color: kind.cloth,
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(6),
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(6),
                  ),
                  // 사진 가장자리의 투명한 여백이 보이지 않게 가운데를 조금 키운다.
                  // 설정에서 올린 커버 사진은 여백이 없으니 그대로 채운다.
                  child: switch (LookScope.imageOf(context, LookSlot.cover)) {
                    final custom? => Image.memory(
                      custom.bytes,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                    ),
                    null => Transform.scale(
                      scale: 1.35,
                      child: Image.asset(
                        kind.photo,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                        excludeFromSemantics: true,
                      ),
                    ),
                  },
                ),
              ),
              Center(
                child: Text(
                  label,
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
