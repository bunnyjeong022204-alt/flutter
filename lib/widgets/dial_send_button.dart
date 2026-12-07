import 'package:material_ui/material_ui.dart';

import 'mic_button.dart';

/// 메시지 전송 버튼. 분홍 뜨개 위쪽 화살표(^) 그림만 보이고(2026-12-07 사용자 첨부), 둘레에 원·배경·테두리·그림자는 없다.
/// 입력창 오른쪽에 마이크와 같은 누를 자리(48×48)와 같은 그림 높이로 놓는다.
class DialSendButton extends StatelessWidget {
  const DialSendButton({super.key, required this.onPressed});

  static const label = '메시지 전송';
  static const asset = 'assets/icons/send-knit.png';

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
          // 눌렀을 때도 그림 둘레에 색이 번지지 않게 한다.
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
                // 마이크 원판과 같은 높이에 맞춰, 두 그림의 위아래 끝이 같은 선에 온다.
                child: SizedBox(
                  width: MicButton.tapSize.width,
                  height: MicButton.iconSize,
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
