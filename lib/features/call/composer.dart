import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/textures.dart';
import '../../app/theme/typography.dart';
import '../../widgets/dial_send_button.dart';

/// 화면 아래쪽 받침. 입력창과 통화 종료 안내가 함께 쓴다.
class ComposerTray extends StatelessWidget {
  const ComposerTray({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      // 언덕의 풀빛이 아래로 이어진다.
      color: const Color(0xFF55603F),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
          child: child,
        ),
      ),
    );
  }
}

class Composer extends StatelessWidget {
  const Composer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.sending,
    required this.onSubmit,
    required this.error,
    required this.isMock,
  });

  /// 서버가 받는 메시지 길이 제한(app.py 의 MAX_CHARS).
  static const maxLength = 2000;

  static const defaultNote = '오늘의 이야기를 한 조각 남겨주세요.';
  static const mockNote = '개발용 임시 응답 모드예요. 실제 AI가 아니에요.';

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool sending;
  final VoidCallback onSubmit;
  final String? error;
  final bool isMock;

  @override
  Widget build(BuildContext context) {
    final note = error ?? (isMock ? mockNote : defaultNote);
    final warn = error != null || isMock;

    return ComposerTray(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Transform.rotate(
            angle: -0.0035,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 7, 7, 7),
              decoration: NCTextures.paper(
                color: NCColors.cream,
                border: Border.all(color: NCColors.botEdge),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1550473C),
                    blurRadius: 7,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      autofocus: true,
                      style: NCText.input,
                      textInputAction: TextInputAction.send,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(maxLength),
                      ],
                      // Enter 를 누르면 웹은 입력 연결을 닫는다. 초점은 받는 쪽에서 다시 잡는다.
                      onSubmitted: (_) => onSubmit(),
                      decoration: InputDecoration.collapsed(
                        hintText: '오늘 있었던 일을 적어주세요…',
                        hintStyle: NCText.input.copyWith(
                          color: NCColors.mutedInk.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  DialSendButton(onPressed: sending ? null : onSubmit),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 2),
            child: Text(
              note,
              style: NCText.note.copyWith(
                color: warn ? const Color(0xFFF6C3D1) : const Color(0xD9EFEBE3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
