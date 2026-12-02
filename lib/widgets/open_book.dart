import 'package:material_ui/material_ui.dart';

import '../app/theme/colors.dart';
import '../features/stitch/scene_composer.dart';
import '../features/stitch/stitch_animation.dart';
import '../models/story.dart';
import 'paper_page.dart';

/// 책을 볼 때는 화면 틀을 넓힌다. 이 위젯이 화면에 있는 동안만이다.
class WideFrame extends StatefulWidget {
  const WideFrame({super.key, required this.child});

  /// 넓은 틀을 원하는 화면의 수.
  static final requests = ValueNotifier<int>(0);

  final Widget child;

  @override
  State<WideFrame> createState() => _WideFrameState();
}

class _WideFrameState extends State<WideFrame> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => WideFrame.requests.value++,
    );
  }

  @override
  void dispose() {
    final requests = WideFrame.requests;
    WidgetsBinding.instance.addPostFrameCallback((_) => requests.value--);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 펼친 책의 두 쪽. 가운데 접힌 곳에 그늘이 지고 바깥으로 쪽 가장자리가 겹쳐 보인다.
class OpenBook extends StatelessWidget {
  const OpenBook({super.key, required this.child});

  /// 두 쪽에 걸쳐 놓이는 내용.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.horizontal(
      left: Radius.circular(6),
      right: Radius.circular(6),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 10),
      child: Stack(
        children: [
          // 겹겹이 쌓인 종이 가장자리
          for (final (dx, dy) in const [(5.0, 8.0), (3.0, 5.0), (1.5, 2.5)])
            Positioned.fill(
              left: -dx,
              right: -dx,
              top: dy * 0.2,
              bottom: -dy,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color.lerp(NCColors.cream, NCColors.botEdge, dx / 6),
                  borderRadius: radius,
                  boxShadow: dx == 5
                      ? const [
                          BoxShadow(
                            color: Color(0x40393033),
                            blurRadius: 16,
                            offset: Offset(0, 8),
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ClipRRect(borderRadius: radius, child: child),
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _FoldPainter())),
          ),
        ],
      ),
    );
  }
}

class _FoldPainter extends CustomPainter {
  const _FoldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    final reach = size.width * 0.07;
    final fold = Rect.fromLTRB(middle - reach, 0, middle + reach, size.height);
    canvas.drawRect(
      fold,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0x00000000),
            Color(0x22302018),
            Color(0x55302018),
            Color(0x22302018),
            Color(0x00000000),
          ],
          stops: [0, 0.38, 0.5, 0.62, 1],
        ).createShader(fold),
    );
    // 종이가 둥글게 휘어 바깥쪽이 밝다.
    for (final left in [true, false]) {
      final edge = Rect.fromLTWH(
        left ? 0 : size.width - reach,
        0,
        reach,
        size.height,
      );
      canvas.drawRect(
        edge,
        Paint()
          ..shader = LinearGradient(
            begin: left ? Alignment.centerLeft : Alignment.centerRight,
            end: left ? Alignment.centerRight : Alignment.centerLeft,
            colors: const [Color(0x1EFFFFFF), Color(0x00FFFFFF)],
          ).createShader(edge),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FoldPainter oldDelegate) => false;
}

/// 펼친 두 쪽에 걸친 털실 그림. [showText] 면 오른쪽 쪽 아래에 글이 놓인다.
/// 좁은 화면에서는 글을 책 아래에 따로 둬서 읽을 수 있게 한다.
class PictureSpread extends StatelessWidget {
  const PictureSpread({
    super.key,
    required this.scene,
    required this.seed,
    this.style = PictureStyle.yarn,
    this.date,
    this.title,
    this.body,
    this.showText = false,
    this.animate = false,
    this.onCompleted,
    this.label = '실뜨기 그림',
  });

  /// 이보다 좁으면 글을 책 아래에 둔다.
  static const textInsideWidth = 640.0;
  static const readMoreLabel = '이어 읽기';

  final SceneSpec? scene;
  final int seed;
  final PictureStyle style;
  final String? date;
  final String? title;
  final String? body;
  final bool showText;
  final bool animate;
  final VoidCallback? onCompleted;
  final String label;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final inside = showText && box.maxWidth >= textInsideWidth;
        final scale = (box.maxWidth - 12) / sceneSize.width;
        final painting = YarnPainting(
          scene: scene,
          seed: seed,
          style: style,
          animate: animate,
          onCompleted: onCompleted,
          label: label,
        );
        return Column(
          children: [
            OpenBook(
              child: Stack(
                children: [
                  painting,
                  if (inside)
                    Positioned.fromRect(
                      rect: Rect.fromLTRB(
                        textArea.left * scale,
                        (textArea.top - 40) * scale,
                        (sceneSize.width - 18) * scale,
                        (sceneSize.height - 14) * scale,
                      ),
                      child: _TextPanel(date: date, title: title, body: body),
                    ),
                ],
              ),
            ),
            if (showText && !inside) ...[
              const SizedBox(height: 10),
              // 펼친 책(OpenBook)과 같은 좌우 여백으로 가장자리를 맞춘다.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: PaperPage(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (date != null) Text(date!, style: NCBookText.small),
                      if (title != null) ...[
                        const SizedBox(height: 6),
                        Text(title!, style: NCBookText.title),
                      ],
                      if (body != null) ...[
                        const SizedBox(height: 8),
                        Text(body!, style: NCBookText.body),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// 그림이 종이로 스며드는 자리에 놓인 글. 넘치면 이어 읽기로 전체를 보여준다.
class _TextPanel extends StatelessWidget {
  const _TextPanel({this.date, this.title, this.body});

  final String? date;
  final String? title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            NCColors.cream.withValues(alpha: 0),
            NCColors.cream.withValues(alpha: 0.93),
            NCColors.cream.withValues(alpha: 0.96),
          ],
          stops: const [0, 0.24, 1],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, panel) {
          // 그림이 흐려지는 윗부분은 비워 둔다.
          final fade = panel.maxHeight * 0.2;
          return Padding(
            padding: EdgeInsets.fromLTRB(14, fade, 14, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (date != null)
                  Text(date!, maxLines: 1, style: NCBookText.small),
                if (title != null)
                  Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _titleStyle,
                  ),
                if (body != null)
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => _body(context, box),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  static const _titleStyle = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: Color(0xFF3C3035),
  );
  static const _bodyStyle = TextStyle(
    fontSize: 14,
    height: 1.6,
    color: Color(0xFF3C3035),
  );
  static const _line = 14 * 1.6;
  static const _button = 30.0;

  /// 들어가는 만큼만 보이고, 넘치면 이어 읽기 단추를 둔다.
  Widget _body(BuildContext context, BoxConstraints box) {
    int fit(double height) => (height / _line).floor();
    final painter = TextPainter(
      text: TextSpan(text: body, style: _bodyStyle),
      textDirection: TextDirection.ltr,
      maxLines: fit(box.maxHeight).clamp(1, 60),
    )..layout(maxWidth: box.maxWidth);
    final overflow = painter.didExceedMaxLines;
    painter.dispose();
    final lines = fit(box.maxHeight - (overflow ? _button : 0));
    return ClipRect(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (lines > 0)
            Text(
              body!,
              maxLines: lines,
              overflow: TextOverflow.ellipsis,
              style: _bodyStyle,
            ),
          if (overflow)
            SizedBox(
              height: _button,
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => _readAll(context),
                  child: const Text(PictureSpread.readMoreLabel),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _readAll(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: NCColors.cream,
        title: title == null ? null : Text(title!, style: NCBookText.title),
        content: SingleChildScrollView(
          child: Text(body ?? '', style: NCBookText.body),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }
}

/// 글 중심의 펼친 면: 왼쪽 쪽에 날짜와 제목, 오른쪽 쪽에 본문.
/// 본문이 길면 책이 세로로 늘어난다.
class DiarySpread extends StatelessWidget {
  const DiarySpread({
    super.key,
    required this.month,
    required this.date,
    required this.title,
    required this.body,
    required this.number,
  });

  final String month;
  final String date;
  final String title;
  final String body;
  final int number;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final pageWidth = (box.maxWidth - 12) / 2;
        final roomy = pageWidth > 260;
        final pad = EdgeInsets.all(roomy ? 30 : 16);
        final bodySize = roomy ? 17.0 : 14.0;
        final line = bodySize * NCBookText.body.height!;
        Widget page(Widget child, {required bool left}) => Expanded(
          child: Container(
            decoration: const BoxDecoration(color: Color(0xFFF7F0E2)),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RulePainter(top: pad.top, line: line),
                  ),
                ),
                Padding(padding: pad, child: child),
              ],
            ),
          ),
        );

        return OpenBook(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (box.maxWidth - 12) / sceneSize.aspectRatio,
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  page(
                    left: true,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: const BoxDecoration(
                            color: NCColors.lilac,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                          ),
                          child: Text(
                            month,
                            style: NCBookText.small.copyWith(
                              color: NCColors.inkBlack,
                            ),
                          ),
                        ),
                        SizedBox(height: roomy ? 40 : 18),
                        Text(date, style: NCBookText.small),
                        const SizedBox(height: 10),
                        Text(
                          title,
                          style: NCBookText.title.copyWith(
                            fontSize: roomy ? 26 : 19,
                          ),
                        ),
                        const Spacer(),
                        Text('— ${number * 2 - 1} —', style: NCBookText.small),
                      ],
                    ),
                  ),
                  page(
                    left: false,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          body,
                          style: NCBookText.body.copyWith(fontSize: bodySize),
                        ),
                        const Spacer(),
                        const SizedBox(height: 12),
                        Text(
                          '— ${number * 2} —',
                          textAlign: TextAlign.right,
                          style: NCBookText.small,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 공책처럼 옅은 줄. 본문의 글줄 아래에 맞춘다.
class _RulePainter extends CustomPainter {
  const _RulePainter({required this.top, required this.line});

  final double top;
  final double line;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x14594B45)
      ..strokeWidth = 1;
    for (var v = top + line * 0.95; v < size.height - 20; v += line) {
      canvas.drawLine(Offset(16, v), Offset(size.width - 16, v), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RulePainter oldDelegate) =>
      oldDelegate.top != top || oldDelegate.line != line;
}
