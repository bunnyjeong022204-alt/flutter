import 'package:material_ui/material_ui.dart';

/// 은색 스터드를 한 줄로 박은 장식.
class StudLine extends StatelessWidget {
  const StudLine({super.key, this.count = 15});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 7,
        runSpacing: 7,
        children: [
          for (var i = 0; i < count; i++)
            const SizedBox.square(
              dimension: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: Alignment(-0.4, -0.5),
                    radius: 0.8,
                    colors: [
                      Color(0xFFFFFFFF),
                      Color(0xFFA9A9A3),
                      Color(0xFF535356),
                    ],
                    stops: [0, 0.55, 1],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x8025202A),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
