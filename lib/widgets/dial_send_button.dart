import 'package:material_ui/material_ui.dart';

import 'mic_button.dart';

/// 메시지 전송 버튼. 코바늘로 뜬 분홍 풍선 그림만 보이고, 둘레에 원·배경·테두리·그림자는 없다.
/// 옆의 마이크와 같은 누를 자리(48×56)에 놓고, 풍선 머리가 마이크 원판과 비슷한 크기로 보이게 한다.
class DialSendButton extends StatelessWidget {
  const DialSendButton({super.key, required this.onPressed});

  static const label = '메시지 전송';
  static const asset = 'assets/icons/balloon-send.png';

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: InkWell(
          onTap: onPressed,
          // 눌렀을 때도 풍선 둘레에 색이 번지지 않게 한다.
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          child: SizedBox.fromSize(
            size: MicButton.tapSize,
            child: Center(
              child: AnimatedOpacity(
                opacity: enabled ? 1 : 0.45,
                duration: const Duration(milliseconds: 150),
                // 세로로 긴 풍선이라, 둥근 머리가 마이크 원판과 비슷한 크기가 되도록 높게 놓는다.
                child: SizedBox(
                  width: MicButton.tapSize.width,
                  height: MicButton.tapSize.height,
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
    );
  }
}
