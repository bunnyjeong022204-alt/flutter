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
    this.heard = '',
    this.onMic,
    this.micAvailable = true,
    this.preview = false,
  });

  /// 서버가 받는 메시지 길이 제한(app.py 의 MAX_CHARS).
  static const maxLength = 2000;

  static const defaultNote = '오늘의 이야기를 한 조각 남겨주세요.';
  static const mockNote = '무료 임시 응답 모드예요. 실제 AI가 아니라 정해 둔 말로 답해요.';
  static const listeningTitle = '듣고 있어요…';
  static const listeningNote =
      '다 말하면 마이크나 ‘멈추기’를 눌러 주세요. 들은 글은 입력창에서 확인한 뒤 보내요. '
      '브라우저의 기기 안 받아쓰기로만 들어요.';
  static const stopLabel = '멈추기';

  final TextEditingController controller;
  final FocusNode focusNode;

  /// 오프닝의 대문 너머에 깔아 두는 모양만의 입력줄. 입력창 대신 같은 글꼴의 안내 글을 놓아
  /// 같은 높이를 차지하고, 글을 쓸 수는 없다.
  final bool preview;

  static const hint = '오늘 있었던 일을 적어주세요…';
  final bool sending;
  final VoidCallback onSubmit;
  final String? error;
  final bool isMock;

  /// 마이크를 눌러 음성 입력 상태인지. 쓰던 글과 대화는 그대로 남는다.
  final bool listening;

  /// 받아쓰는 동안 지금까지 들은 글.
  final String heard;
  final VoidCallback? onMic;

  /// 이 브라우저에서 기기 안 받아쓰기를 쓸 수 있는지. 아니면 마이크를 흐리게 끈다.
  final bool micAvailable;

  static final _hintStyle = NCText.input.copyWith(
    color: NCColors.mutedInk.withValues(alpha: 0.7),
  );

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
              // 마이크 · 입력창 · 풍선이 한 줄 가운데에 놓이고 양 끝 여백이 같다.
              padding: const EdgeInsets.all(6),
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
                  MicButton(
                    listening: listening,
                    available: micAvailable,
                    onPressed: onMic,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: listening
                        ? _ListeningStrip(heard: heard, onStop: onMic)
                        : preview
                        ? Text(hint, maxLines: 1, style: _hintStyle)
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
                              hintText: hint,
                              hintStyle: _hintStyle,
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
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

/// 받아쓰는 동안 입력창 자리에 놓여, 들은 글을 바로바로 보여 준다.
class _ListeningStrip extends StatelessWidget {
  const _ListeningStrip({required this.heard, required this.onStop});

  final String heard;
  final VoidCallback? onStop;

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
              heard.isEmpty ? Composer.listeningTitle : heard,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: NCText.input.copyWith(
                color: heard.isEmpty
                    ? const Color(0xFF7B273D)
                    : NCColors.botInk,
              ),
            ),
          ),
          TextButton(
            onPressed: onStop,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              foregroundColor: const Color(0xFF5B4F4A),
            ),
            child: const Text(Composer.stopLabel),
          ),
        ],
      ),
    );
  }
}
