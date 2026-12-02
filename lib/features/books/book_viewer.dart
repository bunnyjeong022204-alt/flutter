import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/story.dart';
import '../../services/library.dart';
import '../../widgets/open_book.dart';
import '../../widgets/paper_page.dart';
import 'book_cover.dart';

/// 날짜순 페이지가 이어지는 펼친 책. 옆으로 넘기거나 단추로 넘긴다.
class BookViewer extends StatefulWidget {
  const BookViewer({
    super.key,
    required this.library,
    required this.kind,
    required this.pageBuilder,
    this.action,
  });

  static const previousLabel = '이전 페이지';
  static const nextLabel = '다음 페이지';
  static const emptyText = '아직 빈 책이에요. 전화를 받고 이야기를 저장하면 첫 장면이 수놓여요.';

  final Library library;
  final BookKind kind;
  final Widget Function(BuildContext, DailyRecord, int number, int total)
  pageBuilder;
  final Widget? action;

  @override
  State<BookViewer> createState() => _BookViewerState();
}

class _BookViewerState extends State<BookViewer> {
  final _pages = PageController();
  int _current = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _turn(int to) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(to);
    } else {
      _pages.animateToPage(
        to,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.library,
      builder: (context, _) {
        final records = widget.library.records;
        final count = records.length;
        final current = math.max(0, math.min(_current, count - 1));
        return WideFrame(
          child: BookScaffold(
            title: widget.kind.title,
            backLabel: '내 책으로',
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
                      : PageView.builder(
                          controller: _pages,
                          itemCount: count,
                          onPageChanged: (page) =>
                              setState(() => _current = page),
                          itemBuilder: (context, index) => _Leaf(
                            controller: _pages,
                            index: index,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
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
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: BookViewer.previousLabel,
                        onPressed: current > 0
                            ? () => _turn(current - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded),
                        color: NCColors.cocoaBrown,
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          count == 0 ? '' : '${current + 1} / $count',
                          textAlign: TextAlign.center,
                          style: NCBookText.body,
                        ),
                      ),
                      IconButton(
                        tooltip: BookViewer.nextLabel,
                        onPressed: current < count - 1
                            ? () => _turn(current + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded),
                        color: NCColors.cocoaBrown,
                      ),
                    ],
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

/// 책장을 넘기듯 가장자리를 축으로 살짝 돌린다.
class _Leaf extends StatelessWidget {
  const _Leaf({
    required this.controller,
    required this.index,
    required this.child,
  });

  final PageController controller;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        var offset = 0.0;
        if (controller.hasClients && controller.position.haveDimensions) {
          offset = (index - controller.page!).clamp(-1.0, 1.0);
        }
        return Transform(
          alignment: offset > 0 ? Alignment.centerLeft : Alignment.centerRight,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(-offset * 0.45),
          child: child,
        );
      },
    );
  }
}
