import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/typography.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/sound_service.dart';
import 'call_controller.dart';
import 'call_header.dart';
import 'composer.dart';
import 'rising_words.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.aiService,
    required this.sound,
    required this.onProgress,
    required this.onHangUp,
  });

  final AiService aiService;
  final SoundController sound;

  /// 사용자의 말이 달라질 때마다 부른다. 통화 중에 화면이 닫혀도 내용이 남는다.
  final ValueChanged<CallDraft> onProgress;

  /// 끊기를 누르면 그때까지의 통화를 넘긴다.
  final ValueChanged<CallDraft> onHangUp;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  late final CallController _call = CallController(widget.aiService);
  final _input = TextEditingController();
  final _inputFocus = FocusNode();

  /// 마이크를 눌러 음성 입력 상태인지. 같은 대화와 세션을 그대로 쓴다.
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _call.addListener(_keepProgress);
    _call.checkServer();
  }

  @override
  void dispose() {
    _refocus?.cancel();
    _call.dispose();
    _input.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  /// 마지막으로 보관한 말의 수.
  int _kept = CallController.openingLines.length;

  void _keepProgress() {
    final draft = _call.snapshot();
    if (draft.messages.length == _kept) return;
    _kept = draft.messages.length;
    widget.onProgress(draft);
  }

  Timer? _refocus;

  /// 입력창을 다시 열어, 이어서 바로 쓸 수 있게 한다.
  /// 초점을 놓은 것이 반영된 뒤에 다시 잡아야 새 입력 연결이 생긴다.
  void _refocusInput() {
    _inputFocus.unfocus();
    _refocus?.cancel();
    _refocus = Timer(Duration.zero, _inputFocus.requestFocus);
  }

  Future<void> _submit() async {
    _refocusInput();
    final text = _input.text.trim();
    if (text.isEmpty || _call.waiting) return;
    _input.clear();

    final sent = await _call.send(text);
    if (sent || !mounted) return;

    // 실패하면 글을 되돌려 준다. 그사이에 새로 쓴 글도 지우지 않는다.
    final typed = _input.text;
    final restored = typed.isEmpty ? text : '$text $typed';
    _input.value = TextEditingValue(
      text: restored,
      selection: TextSelection.collapsed(offset: restored.length),
    );
  }

  /// 음성 입력과 글쓰기를 오간다. 음성 인식은 아직 없어서 상태만 바뀐다.
  void _toggleMic() {
    setState(() => _listening = !_listening);
    if (_listening) {
      _inputFocus.unfocus();
    } else {
      _refocusInput();
    }
  }

  void _hangUp() {
    widget.sound.playConnection();
    widget.onHangUp(_call.snapshot());
  }

  @override
  Widget build(BuildContext context) {
    // 통화 화면은 도움말 풍선까지 모두 에이투지체를 쓴다.
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: NCFonts.chat),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: NCFonts.chat),
        child: FogBackground(
          child: ListenableBuilder(
            listenable: _call,
            builder: (context, _) => _buildChat(),
          ),
        ),
      ),
    );
  }

  Widget _buildChat() {
    return Column(
      children: [
        CallHeader(
          elapsed: () => _call.elapsed,
          onHangUp: _hangUp,
          sound: widget.sound,
        ),
        // 언덕 위의 사람, 그 머리 위로 대화가 피어오른다.
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final figure = box.maxWidth / StandingFigure.design.aspectRatio;
              final head =
                  figure *
                  StandingFigure.headTop /
                  StandingFigure.design.height;
              return Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    bottom: figure - head + 4,
                    child: RisingWords(
                      messages: _call.messages,
                      waiting: _call.waiting,
                    ),
                  ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: StandingFigure(),
                  ),
                ],
              );
            },
          ),
        ),
        Composer(
          controller: _input,
          focusNode: _inputFocus,
          sending: _call.waiting,
          onSubmit: _submit,
          error: _call.error,
          isMock: _call.isMock,
          listening: _listening,
          onMic: _toggleMic,
        ),
      ],
    );
  }
}
