import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/textures.dart';

/// 위에 탭 세 개가 있는 연보라 색인 카드.
class IndexTabCard extends StatelessWidget {
  const IndexTabCard({super.key, required this.child});

  final Widget child;

  static const double _tabHeight = 26;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 330),
      child: PhysicalShape(
        clipper: const _TabClipper(_tabHeight),
        // 지정하지 않으면 안쪽 종이 무늬가 탭 사이까지 덮는다.
        clipBehavior: Clip.antiAlias,
        color: NCColors.lilac,
        elevation: 8,
        shadowColor: const Color(0x66393033),
        child: DecoratedBox(
          decoration: NCTextures.paper(color: NCColors.lilac, opacity: 0.28),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, _tabHeight + 20, 24, 22),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _TabClipper extends CustomClipper<Path> {
  const _TabClipper(this.tabHeight);

  final double tabHeight;

  @override
  Path getClip(Size size) {
    final h = tabHeight;
    final third = size.width / 3;
    final path = Path()..moveTo(0, h);
    for (var i = 0; i < 3; i++) {
      final left = i * third;
      final right = left + third;
      path
        ..lineTo(left + third * 0.04, h)
        ..cubicTo(
          left + third * 0.14,
          h,
          left + third * 0.12,
          0,
          left + third * 0.26,
          0,
        )
        ..lineTo(right - third * 0.26, 0)
        ..cubicTo(
          right - third * 0.12,
          0,
          right - third * 0.14,
          h,
          right - third * 0.04,
          h,
        );
    }
    return path
      ..lineTo(size.width, h)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant _TabClipper oldClipper) =>
      oldClipper.tabHeight != tabHeight;
}
