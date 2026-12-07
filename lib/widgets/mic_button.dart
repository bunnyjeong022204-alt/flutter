import 'package:material_ui/material_ui.dart';

/// 입력창 옆의 마이크. 누르면 음성 입력 상태가 되고, 다시 누르면 글쓰기로 돌아온다.
/// 분홍 실로 땋은 마이크 그림이고(2026-12-07 사용자 첨부), 입력창 왼쪽에 전송 단추와 같은 높이로 놓인다.
/// 켜지면 살짝 커지고 둘레에 분홍빛이 돈다.
class MicButton extends StatelessWidget {
  const MicButton({
    super.key,
    required this.listening,
    required this.onPressed,
    this.available = true,
  });

  static const startLabel = '음성 입력 시작';
  static const stopLabel = '음성 입력 끝내기';
  static const offLabel = '음성 입력 꺼짐';
  static const asset = 'assets/icons/mic-knit.png';

  /// 풍선 전송 단추와 같은 누를 자리와 그림 높이. 두 그림의 위아래 끝이 같은 선에 맞는다.
  static const tapSize = Size(48, 48);
  static const iconSize = 42.0;

  final bool listening;
  final VoidCallback? onPressed;

  /// 기기 안 받아쓰기를 쓸 수 없으면 false. 흐리게 보이고, 누르면 글 입력 안내만 띄운다.
  final bool available;

  @override
  Widget build(BuildContext context) {
    final label = listening
        ? stopLabel
        : available
        ? startLabel
        : offLabel;
    final enabled = onPressed != null && available;
    final quick = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        toggled: listening,
        enabled: enabled,
        label: label,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          child: SizedBox.fromSize(
            size: tapSize,
            child: Center(
              child: AnimatedOpacity(
                opacity: enabled ? 1 : 0.45,
                duration: quick,
                child: AnimatedScale(
                  scale: listening ? 1.08 : 1,
                  duration: quick,
                  curve: Curves.easeOutCubic,
                  child: AnimatedContainer(
                    duration: quick,
                    width: iconSize,
                    height: iconSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        if (listening)
                          const BoxShadow(
                            color: Color(0x88F4A1BE),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                      ],
                    ),
                    child: Image.asset(
                      asset,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
