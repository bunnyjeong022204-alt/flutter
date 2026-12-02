import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/textures.dart';
import '../../app/theme/typography.dart';
import '../../widgets/dial_send_button.dart';
import '../../widgets/mic_button.dart';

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
    this.listening = false,
    this.onMic,
  });

  /// 서버가 받는 메시지 길이 제한(app.py 의 MAX_CHARS).
  static const maxLength = 2000;

  static const defaultNote = '오늘의 이야기를 한 조각 남겨주세요.';
  static const mockNote = '개발용 임시 응답 모드예요. 실제 AI가 아니에요.';
  static const listeningTitle = '음성 입력';
  static const listeningNote =
      '음성 인식은 아직 연결되지 않아 소리를 듣거나 보내지 않아요. 마이크를 다시 누르면 글로 쓸 수 있어요.';
  static const backToTextLabel = '글로 쓰기';

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool sending;
  final VoidCallback onSubmit;
  final String? error;
  final bool isMock;

  /// 마이크를 눌러 음성 입력 상태인지. 쓰던 글과 대화는 그대로 남는다.
  final bool listening;
  final VoidCallback? onMic;

  @override
  Widget build(BuildContext context) {
    final note = listening
        ? listeningNote
        : error ?? (isMock ? mockNote : defaultNote);
    final warn = !listening && (error != null || isMock);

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
                    child: listening
                        ? _ListeningStrip(onBackToText: onMic)
                        : TextField(
                            controller: controller,
                            focusNode: focusNode,
                            autofocus: true,
                            style: NCText.input,
                            minLines: 1,
                            maxLines: 3,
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
                  const SizedBox(width: 6),
                  MicButton(listening: listening, onPressed: onMic),
                  const SizedBox(width: 6),
                  // 음성 입력 중에는 보낼 글이 없다.
                  DialSendButton(
                    onPressed: sending || listening ? null : onSubmit,
                  ),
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

/// 음성 입력 상태에서 입력창 자리에 놓인다. 소리를 듣는 척하지 않는다.
class _ListeningStrip extends StatelessWidget {
  const _ListeningStrip({required this.onBackToText});

  final VoidCallback? onBackToText;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: Composer.listeningTitle,
      child: Row(
        children: [
          const Icon(
            Icons.graphic_eq_rounded,
            size: 18,
            color: Color(0xFF9E6274),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              Composer.listeningTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: NCText.input.copyWith(color: const Color(0xFF7B273D)),
            ),
          ),
          TextButton(
            onPressed: onBackToText,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              foregroundColor: const Color(0xFF5B4F4A),
            ),
            child: const Text(Composer.backToTextLabel),
          ),
        ],
      ),
    );
  }
}
