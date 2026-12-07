import 'package:material_ui/material_ui.dart';

import '../app/theme/colors.dart';

/// 페이지 아래의 조작 단추(그림 다운로드·그림 다시 만들기·글 수정·꾸미기·페이지 삭제 등).
/// 모두 같은 높이·테두리·글자로 맞춰 한눈에 같은 묶음으로 보이게 한다(2026-12-07 사용자 요청).
/// [danger] 는 지우기처럼 되돌리기 어려운 동작이다.
class ActionPill extends StatelessWidget {
  const ActionPill({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.danger = false,
  });

  static const height = 40.0;

  final VoidCallback? onPressed;
  final Widget icon;
  final Widget label;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final ink = danger ? NCColors.danger : NCColors.cherryBurgundy;
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: icon,
      label: label,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, height),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        foregroundColor: ink,
        iconColor: ink,
        backgroundColor: NCColors.cream,
        disabledForegroundColor: NCColors.mutedInk,
        // 글꼴은 화면의 글꼴(다이어리는 에이투지체)을 그대로 따른다.
        textStyle: DefaultTextStyle.of(context).style
            .copyWith(fontSize: 14, fontWeight: FontWeight.w700),
        shape: const StadiumBorder(),
        side: BorderSide(
          color: danger
              ? NCColors.danger.withValues(alpha: 0.5)
              : NCColors.botEdge,
        ),
        iconSize: 18,
      ),
    );
  }
}

/// 조작 단추 묶음. 가운데 정렬, 같은 간격으로 놓고 좁으면 다음 줄로 넘긴다.
class ActionPillRow extends StatelessWidget {
  const ActionPillRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: children,
    ),
  );
}
