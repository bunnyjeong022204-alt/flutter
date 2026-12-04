import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'gate_blooms.dart';

/// 덩굴무늬 철제 양문 대문. 실제 철문 사진을 분홍빛 회색 철 색으로 다듬어
/// 왼쪽 기둥·왼쪽 문짝·오른쪽 문짝·오른쪽 기둥 네 장으로 나눠 쓴다(assets/garden/).
/// [open] 은 0(닫힘)에서 1(활짝 열림)까지이고, 두 문짝이 경첩을 축으로 안쪽으로 열린다.
/// [blooms] 가 있으면 기록한 날만큼 자란 뜨개 장식을 사진 위에 얹는다. 없으면 장식 없는 철문이다.
class GardenGate extends StatelessWidget {
  const GardenGate({super.key, this.open = 0, this.blooms});

  /// 기둥까지 포함한 대문 전체의 설계 크기(사진 픽셀).
  static const design = Size(673, 649);

  // 네 장은 높이가 같고 가로로 이어 붙는다.
  static const _postLeft = (
    asset: 'assets/garden/gate_post_left.webp',
    left: 0.0,
    width: 24.0,
  );
  static const _leafLeft = (
    asset: 'assets/garden/gate_leaf_left.webp',
    left: 24.0,
    width: 311.0,
  );
  static const _leafRight = (
    asset: 'assets/garden/gate_leaf_right.webp',
    left: 335.0,
    width: 311.0,
  );
  static const _postRight = (
    asset: 'assets/garden/gate_post_right.webp',
    left: 646.0,
    width: 27.0,
  );

  static const _pieces = [_postLeft, _leafLeft, _leafRight, _postRight];

  /// 첫 화면에서 대문이 늦게 뜨지 않도록 미리 읽어 둔다.
  static Future<void> precache(BuildContext context) => Future.wait([
    for (final piece in _pieces)
      precacheImage(AssetImage(piece.asset), context),
  ]);

  final double open;
  final GateBlooms? blooms;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final k = box.maxWidth / design.width;
        final angle = open * 1.38;

        Widget place(
          ({String asset, double left, double width}) piece, {
          Widget Function(Widget child)? wrap,
        }) {
          final photo = _Photo(asset: piece.asset, scale: k);
          final decor = blooms;
          final image = decor == null
              ? photo
              : Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    photo,
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: GateBloomPainter(
                          blooms: decor,
                          piece: _pieces.indexOf(piece),
                          pieceLeft: piece.left,
                          scale: k,
                        ),
                      ),
                    ),
                  ],
                );
          return Positioned(
            left: piece.left * k,
            top: 0,
            width: piece.width * k,
            height: design.height * k,
            child: wrap == null ? image : wrap(image),
          );
        }

        Widget swing(Widget child, {required bool right}) => Transform(
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0016)
            ..rotateY(right ? angle : -angle),
          child: child,
        );

        return ExcludeSemantics(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              place(_leafLeft, wrap: (c) => swing(c, right: false)),
              place(_leafRight, wrap: (c) => swing(c, right: true)),
              // 기둥은 문짝 경첩을 덮도록 위에 둔다.
              place(_postLeft),
              place(_postRight),
            ],
          ),
        );
      },
    );
  }
}

/// 사진 한 장과 그 아래 살짝 번진 그림자. 그림자는 문짝과 함께 돈다.
class _Photo extends StatelessWidget {
  const _Photo({required this.asset, required this.scale});

  final String asset;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final blur = (2.4 * scale * 2.2).clamp(0.8, 4.0);
    return RepaintBoundary(
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          Transform.translate(
            offset: Offset(3 * scale * 2.2, 5 * scale * 2.2),
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: Image.asset(
                asset,
                fit: BoxFit.fill,
                color: const Color(0x38403038),
                colorBlendMode: BlendMode.srcIn,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
          Image.asset(
            asset,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
          ),
        ],
      ),
    );
  }
}
