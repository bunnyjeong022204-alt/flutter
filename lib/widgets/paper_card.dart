import 'package:flutter/material.dart';

import '../app/theme/theme.dart';

/// 채팅 메시지 쪽지. 봇은 미색 종이, 사용자는 연분홍 메모지.
/// 살짝 비뚤게 놓이고, 왼쪽에 얇은 색 띠가 있다.
class NCPaperSlip extends StatelessWidget {
  const NCPaperSlip({super.key, required this.text, this.fromUser = false, this.maxWidthFactor});

  final String text;
  final bool fromUser;

  /// 화면 너비 대비 최대 너비 (기본: 봇 0.88, 사용자 0.82)
  final double? maxWidthFactor;

  @override
  Widget build(BuildContext context) {
    final paper = fromUser ? NCPaper.memo : NCPaper.slip;
    final radius = fromUser
        ? const BorderRadius.only(
            topLeft: Radius.circular(1),
            topRight: Radius.circular(2),
            bottomRight: Radius.circular(7),
            bottomLeft: Radius.circular(2),
          )
        : const BorderRadius.only(
            topLeft: Radius.circular(2),
            topRight: Radius.circular(9),
            bottomRight: Radius.circular(8),
            bottomLeft: Radius.circular(2),
          );
    return LayoutBuilder(builder: (context, c) {
      final maxW = c.maxWidth * (maxWidthFactor ?? (fromUser ? 0.82 : 0.88));
      return Align(
        alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Transform.rotate(
          angle: fromUser ? NCTilt.user : NCTilt.bot,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: DecoratedBox(
              decoration: paper.decoration(
                border: Border.all(color: fromUser ? NCColors.memoBorder : NCColors.slipBorder),
                borderRadius: radius,
                boxShadow: NCShadows.paper,
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 3, color: (fromUser ? NCColors.memoEdge : NCColors.slipEdge).withAlpha(140)),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 16, 17, 15),
                          child: Text(text, style: fromUser ? NCTypography.chatUser : NCTypography.chatBot),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// 일반 종이 카드 (기록 카드, 안내 카드 등).
class NCPaperCard extends StatelessWidget {
  const NCPaperCard({
    super.key,
    required this.child,
    this.paper = NCPaper.cream,
    this.padding = const EdgeInsets.all(NCSpacing.xl),
    this.tilt = 0,
    this.lifted = false,
  });

  final Widget child;
  final NCPaper paper;
  final EdgeInsetsGeometry padding;

  /// 기울기 (라디안). [NCTilt] 값을 쓰면 된다.
  final double tilt;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: paper.decoration(
        border: Border.all(color: Colors.black.withAlpha(22)),
        borderRadius: BorderRadius.circular(NCRadius.paper),
        boxShadow: lifted ? NCShadows.lifted : NCShadows.paper,
      ),
      child: Padding(padding: padding, child: child),
    );
    return tilt == 0 ? card : Transform.rotate(angle: tilt, child: card);
  }
}

/// 인덱스 탭 폴더 카드 (레퍼런스: 라일락 탭 폴더). 위쪽에 탭 3개가 솟아 있다.
class NCIndexCard extends StatelessWidget {
  const NCIndexCard({super.key, required this.child, this.tilt = NCTilt.card});

  final Widget child;
  final double tilt;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: tilt,
      child: PhysicalShape(
        clipper: const _IndexTabClipper(),
        color: NCColors.lilac,
        elevation: 6,
        shadowColor: const Color(0x6639302F),
        child: DecoratedBox(
          decoration: NCPaper.lilac.decoration(),
          child: Padding(padding: const EdgeInsets.fromLTRB(25, 46, 25, 25), child: child),
        ),
      ),
    );
  }
}

class _IndexTabClipper extends CustomClipper<Path> {
  const _IndexTabClipper();

  @override
  Path getClip(Size s) {
    const tab = 26.0;
    final w = s.width;
    // 탭 3개: 왼쪽, 가운데, 오른쪽
    return Path()
      ..moveTo(0, tab)
      ..lineTo(w * .02, tab * .3)
      ..quadraticBezierTo(w * .03, 0, w * .06, 0)
      ..lineTo(w * .27, 0)
      ..quadraticBezierTo(w * .30, 0, w * .31, tab * .3)
      ..lineTo(w * .335, tab * .75)
      ..lineTo(w * .355, tab * .3)
      ..quadraticBezierTo(w * .365, 0, w * .395, 0)
      ..lineTo(w * .60, 0)
      ..quadraticBezierTo(w * .63, 0, w * .64, tab * .3)
      ..lineTo(w * .665, tab * .75)
      ..lineTo(w * .685, tab * .3)
      ..quadraticBezierTo(w * .695, 0, w * .725, 0)
      ..lineTo(w * .94, 0)
      ..quadraticBezierTo(w * .97, 0, w * .98, tab * .3)
      ..lineTo(w, tab)
      ..lineTo(w, s.height)
      ..lineTo(0, s.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// 대문자 라벨 (예: CALL ARCHIVE / 001)
class NCLabel extends StatelessWidget {
  const NCLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: color == null ? NCTypography.label : NCTypography.label.copyWith(color: color));
}
