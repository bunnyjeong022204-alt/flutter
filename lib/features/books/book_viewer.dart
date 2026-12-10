import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/textures.dart';
import '../../models/story.dart';
import '../../services/library.dart';
import '../../widgets/paper_page.dart';
import 'book_cover.dart';

/// 날짜순 페이지가 이어지는 펼친 책. 옆으로 밀거나 단추로 넘긴다.
///
/// 넘길 때는 진짜 책처럼 지금 쪽이 왼쪽 책등을 축으로 들려 넘어가고, 그 아래에
/// 다음 쪽이 깔려 있다가 드러난다. 앞으로 돌아갈 때는 앞 쪽이 다시 내려와 덮인다.
class BookViewer extends StatefulWidget {
  const BookViewer({
    super.key,
    required this.library,
    required this.kind,
    required this.pageBuilder,
    this.action,
    this.diaryId,
  });

  static const previousLabel = '이전 페이지';
  static const nextLabel = '다음 페이지';
  static const emptyText = '아직 기록이 없어요. 대화를 마치고 오늘의 페이지를 저장하면 첫 기록이 담겨요.';

  /// 한 장이 넘어가는 시간.
  static const turnDuration = Duration(milliseconds: 520);

  final Library library;
  final BookKind kind;
  final Widget Function(BuildContext, DailyRecord, int number, int total)
  pageBuilder;
  final Widget? action;

  /// 펼칠 다이어리. 없으면 기본 다이어리다. 이 다이어리의 기록만 넘긴다.
  final String? diaryId;

  @override
  State<BookViewer> createState() => _BookViewerState();
}

class _BookViewerState extends State<BookViewer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: BookViewer.turnDuration,
  );
  int _current = 0;

  /// 넘기는 중인 방향. 1 은 다음 쪽, -1 은 이전 쪽, 0 은 멈춤.
  int _direction = 0;

  /// 손으로 미는 거리와 넘김 칸의 너비.
  double _drag = 0;
  double _width = 1;

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  /// 넘기던 장을 그 자리에서 끝낸다. 연달아 누르면 앞 장을 마저 넘기고 다음 장을 넘긴다.
  void _settle() {
    if (_direction == 0) return;
    _flip.stop();
    setState(() {
      _current += _direction;
      _direction = 0;
      _flip.value = 0;
    });
  }

  Future<void> _turn(int step, int count) async {
    _settle();
    final to = _current + step;
    if (to < 0 || to >= count) return;
    if (_reduced) {
      setState(() => _current = to);
      return;
    }
    setState(() => _direction = step);
    _flip.value = 0;
    await _finish();
  }

  /// 남은 만큼 넘기고 쪽을 바꾼다. 도중에 다른 넘김이 시작되면 그쪽이 마무리한다.
  Future<void> _finish() async {
    final direction = _direction;
    final remaining = 1 - _flip.value;
    await _flip.animateTo(
      1,
      duration: BookViewer.turnDuration * remaining,
      curve: Curves.easeInOutCubic,
    );
    if (mounted && _direction == direction && _flip.value == 1) _settle();
  }

  void _dragStart(DragStartDetails details) {
    _settle();
    _drag = 0;
  }

  void _dragUpdate(DragUpdateDetails details, int count) {
    _drag += details.delta.dx;
    if (_direction == 0) {
      // 왼쪽으로 밀면 다음 쪽, 오른쪽으로 밀면 이전 쪽
      final step = _drag < 0 ? 1 : -1;
      final to = _current + step;
      if (_drag == 0 || to < 0 || to >= count) return;
      setState(() => _direction = step);
    }
    final progress = (-_drag * _direction / _width).clamp(0.0, 1.0);
    _flip.value = progress;
    if (progress == 0) setState(() => _direction = 0);
  }

  Future<void> _dragEnd(DragEndDetails details) async {
    if (_direction == 0) return;
    if (_reduced) {
      _flip.value = 1;
      _settle();
      return;
    }
    final fling = -(details.primaryVelocity ?? 0) * _direction;
    if (_flip.value > 0.33 || fling > 600) {
      await _finish();
    } else {
      final direction = _direction;
      await _flip.animateBack(
        0,
        duration: BookViewer.turnDuration * _flip.value,
        curve: Curves.easeOutCubic,
      );
      if (mounted && _direction == direction) setState(() => _direction = 0);
    }
  }

  Widget _page(List<DailyRecord> records, int index) {
    return DecoratedBox(
      // 넘어가는 장이 아래 장을 가리도록 바탕과 같은 종이를 깐다.
      decoration: NCTextures.paper(
        color: NCColors.paperMint,
        asset: NCTextures.mintAsset,
        opacity: 0.35,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          BookScaffold.edge,
          8,
          BookScaffold.edge,
          18,
        ),
        child: KeyedSubtree(
          key: ValueKey(records[index].id),
          child: widget.pageBuilder(
            context,
            records[index],
            index + 1,
            records.length,
          ),
        ),
      ),
    );
  }

  Widget _pages(List<DailyRecord> records) {
    final count = records.length;
    return LayoutBuilder(
      builder: (context, box) {
        _width = math.max(box.maxWidth, 1);
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: _dragStart,
          onHorizontalDragUpdate: (d) => _dragUpdate(d, count),
          onHorizontalDragEnd: _dragEnd,
          child: AnimatedBuilder(
            animation: _flip,
            builder: (context, _) {
              if (_direction == 0) return _page(records, _current);
              // 다음 쪽: 지금 쪽이 넘어가고 아래에 다음 쪽이 있다.
              // 이전 쪽: 지금 쪽 위로 앞 쪽이 내려온다.
              final forward = _direction > 0;
              final under = forward ? _current + 1 : _current;
              final over = forward ? _current : _current - 1;
              final lift = forward ? _flip.value : 1 - _flip.value;
              return Stack(
                fit: StackFit.expand,
                children: [
                  ExcludeSemantics(
                    excluding: !forward,
                    child: _page(records, under),
                  ),
                  // 넘어가는 장이 드리우는 그늘. 들릴수록 옅어진다.
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color.fromRGBO(48, 32, 24, 0.22 * (1 - lift)),
                            const Color(0x00302018),
                          ],
                          stops: const [0, 0.6],
                        ),
                      ),
                    ),
                  ),
                  _Turning(
                    lift: lift,
                    child: ExcludeSemantics(
                      excluding: forward,
                      child: _page(records, over),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.library,
      builder: (context, _) {
        final library = widget.library;
        final diary = library.diaryById(
          widget.diaryId ?? library.defaultDiaryId,
        );
        final records = diary == null
            ? const <DailyRecord>[]
            : library.recordsIn(diary.id);
        final count = records.length;
        if (_current > count - 1) {
          _current = math.max(0, count - 1);
          _direction = 0;
        }
        // 넘기는 중이면 도착할 쪽을 기준으로 단추와 쪽수를 보여준다.
        final shown = math.max(0, math.min(_current + _direction, count - 1));
        return BookScaffold(
          title: diary == null
              ? viewLabel(library, widget.kind)
              : Library.labelOf(diary),
          backLabel: '다이어리로',
          onBack: () => Navigator.pop(context),
          action: widget.action,
          child: Column(
            children: [
              Expanded(
                child: records.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            BookViewer.emptyText,
                            textAlign: TextAlign.center,
                            style: NCBookText.body,
                          ),
                        ),
                      )
                    : ClipRect(child: _pages(records)),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: BookViewer.previousLabel,
                      onPressed: shown > 0 ? () => _turn(-1, count) : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                      color: NCColors.cocoaBrown,
                    ),
                    SizedBox(
                      width: 90,
                      child: Text(
                        count == 0 ? '' : '${shown + 1} / $count',
                        textAlign: TextAlign.center,
                        style: NCBookText.body,
                      ),
                    ),
                    IconButton(
                      tooltip: BookViewer.nextLabel,
                      onPressed: shown < count - 1
                          ? () => _turn(1, count)
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                      color: NCColors.cocoaBrown,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 왼쪽 책등을 축으로 들려 넘어가는 장. [lift] 0 은 펼쳐진 채, 1 은 거의 다 넘어간 상태다.
/// 들릴수록 장이 기울며 앞으로 다가오고, 종이 안쪽에 그늘이 진다.
class _Turning extends StatelessWidget {
  const _Turning({required this.lift, required this.child});

  final double lift;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (lift >= 1) return const SizedBox.shrink();
    final angle = lift * math.pi / 2;
    return Transform(
      alignment: Alignment.centerLeft,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0009)
        ..rotateY(-angle),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color.fromRGBO(255, 255, 255, 0.10 * lift),
                    Color.fromRGBO(40, 28, 20, 0.30 * lift),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
