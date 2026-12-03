import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/typography.dart';
import '../../models/chat_message.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/sound_service.dart';
import '../../services/voice_service.dart';
import '../../services/voice_stub.dart';
import '../../widgets/paper_page.dart';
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
    this.voice = const NoVoice(),
  });

  static const unsupportedNotice = '이 브라우저는 음성 입력을 지원하지 않아요. 글로 적어 주세요.';
  static const deniedNotice = '마이크를 쓸 수 없어요. 브라우저에서 마이크를 허용하거나 글로 적어 주세요.';
  static const noSpeechNotice = '말소리를 듣지 못했어요. 다시 눌러 말하거나 글로 적어 주세요.';
  static const failedNotice = '음성 입력이 멈췄어요. 글로 적어 주세요.';
  static const privacyQuestion =
      '음성 입력은 브라우저의 받아쓰기 기능을 써요. Chrome 에서는 말한 소리가 '
      '글자로 바뀌려고 Google 서버로 보내져요. 일필로 서버로는 소리를 보내지 않아요.\n\n'
      '바뀐 글은 입력창에 들어가고, 확인한 뒤 직접 보내요.';
  static const privacyAction = '음성으로 말하기';

  /// 이번에 앱을 연 동안 음성 안내에 동의했는지. 새로 열면 다시 묻는다.
  static bool privacyAccepted = false;

  final AiService aiService;
  final SoundController sound;

  /// 받아쓰기와 읽어 주기. 음성으로 보낸 말에 온 답만 소리 내어 읽는다.
  final VoiceService voice;

  /// 사용자의 말이 달라질 때마다 부른다. 통화 중에 화면이 닫혀도 내용이 남는다.
  final ValueChanged<CallDraft> onProgress;

  /// 끊기를 누르면 그때까지의 통화를 넘긴다.
  final ValueChanged<CallDraft> onHangUp;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen>
    with SingleTickerProviderStateMixin {
  late final CallController _call = CallController(widget.aiService);
  final _input = TextEditingController();
  final _inputFocus = FocusNode();

  /// 마이크를 눌러 받아쓰는 중인지. 같은 대화와 세션을 그대로 쓴다.
  bool _listening = false;

  /// 받아쓰는 동안 지금까지 들은 글.
  String _heard = '';

  /// 입력창의 글이 받아쓰기로 들어왔는지. 그렇게 보낸 말의 답은 읽어 준다.
  bool _spoken = false;

  /// 음성 입력이 안 될 때 입력줄 아래에 띄우는 안내. 대화창에는 알림 띠가 없다.
  String? _voiceNotice;

  /// 대문을 지나 들어온 뒤, 머리줄·대화·입력줄이 제자리에 자리 잡는 움직임.
  late final AnimationController _arrive = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void initState() {
    super.initState();
    _call.addListener(_keepProgress);
    _call.checkServer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_arrive.isDismissed && !_arrive.isAnimating) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _arrive.value = 1;
      } else {
        _arrive.forward();
      }
    }
  }

  @override
  void dispose() {
    widget.voice.stopListening();
    widget.voice.stopSpeaking();
    _arrive.dispose();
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
    if (_voiceNotice != null) setState(() => _voiceNotice = null);
    final spoken = _spoken;
    _spoken = false;
    _input.clear();

    final sent = await _call.send(text);
    if (!mounted) return;
    if (sent) {
      final last = _call.messages.last;
      if (spoken && last.role == ChatRole.assistant) {
        widget.voice.speak(last.text);
      }
      return;
    }
    _spoken = spoken;

    // 실패하면 글을 되돌려 준다. 그사이에 새로 쓴 글도 지우지 않는다.
    final typed = _input.text;
    final restored = typed.isEmpty ? text : '$text $typed';
    _input.value = TextEditingValue(
      text: restored,
      selection: TextSelection.collapsed(offset: restored.length),
    );
  }

  /// 마이크를 누르면 받아쓰기를 시작하고, 다시 누르면 멈춘다.
  /// 들은 글은 바로 보내지 않고 입력창에 넣어 확인하게 한다.
  Future<void> _toggleMic() async {
    if (_listening) {
      widget.voice.stopListening();
      return;
    }
    if (!widget.voice.canListen) {
      setState(() => _voiceNotice = CallScreen.unsupportedNotice);
      return;
    }
    if (!CallScreen.privacyAccepted) {
      final ok = await confirmAction(
        context,
        message: CallScreen.privacyQuestion,
        action: CallScreen.privacyAction,
      );
      if (!ok || !mounted) return;
      CallScreen.privacyAccepted = true;
    }
    widget.voice.stopSpeaking();
    _inputFocus.unfocus();
    setState(() {
      _listening = true;
      _heard = '';
      _voiceNotice = null;
    });
    widget.voice.listen(
      onText: (text) {
        if (mounted) setState(() => _heard = text);
      },
      onDone: _heardAll,
    );
  }

  void _heardAll(String text, VoiceError? error) {
    if (!mounted) return;
    setState(() {
      _listening = false;
      _heard = '';
    });
    final said = text.trim();
    if (said.isNotEmpty) {
      final typed = _input.text.trim();
      final next = typed.isEmpty ? said : '$typed $said';
      _input.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
      _spoken = true;
    } else if (error != null) {
      setState(
        () => _voiceNotice = switch (error) {
          VoiceError.unsupported => CallScreen.unsupportedNotice,
          VoiceError.denied => CallScreen.deniedNotice,
          VoiceError.noSpeech => CallScreen.noSpeechNotice,
          VoiceError.failed => CallScreen.failedNotice,
        },
      );
    }
    _refocusInput();
  }

  void _hangUp() {
    widget.voice.stopListening();
    widget.voice.stopSpeaking();
    widget.sound.playConnection();
    widget.onHangUp(_call.snapshot());
  }

  @override
  Widget build(BuildContext context) {
    return ConversationTheme(
      child: FogBackground(
        child: ListenableBuilder(
          listenable: _call,
          builder: (context, _) => AnimatedBuilder(
            animation: _arrive,
            builder: (context, _) => _buildChat(),
          ),
        ),
      ),
    );
  }

  /// [start] 부터 [length] 동안 0→1 로 감속한다.
  double _part(double start, double length) => Curves.easeOutCubic.transform(
    ((_arrive.value - start) / length).clamp(0.0, 1.0),
  );

  Widget _buildChat() {
    final header = _part(0, 0.6);
    final words = _part(0.25, 0.75);
    final composer = _part(0.15, 0.65);
    return ConversationStage(
      header: Opacity(
        opacity: header,
        child: Transform.translate(
          offset: Offset(0, -10 * (1 - header)),
          child: CallHeader(
            elapsed: () => _call.elapsed,
            onHangUp: _hangUp,
            sound: widget.sound,
          ),
        ),
      ),
      words: Opacity(
        opacity: words,
        child: RisingWords(messages: _call.messages, waiting: _call.waiting),
      ),
      composer: Opacity(
        opacity: composer,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - composer)),
          child: Composer(
            controller: _input,
            focusNode: _inputFocus,
            sending: _call.waiting,
            onSubmit: _submit,
            error: _voiceNotice ?? _call.error,
            isMock: _call.isMock,
            listening: _listening,
            heard: _heard,
            onMic: _toggleMic,
          ),
        ),
      ),
    );
  }
}

/// 대화창은 도움말 풍선까지 모두 에이투지체를 쓴다.
class ConversationTheme extends StatelessWidget {
  const ConversationTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: NCFonts.chat),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: NCFonts.chat),
        child: child,
      ),
    );
  }
}

/// 대화창의 자리: 위 머리줄, 언덕 위의 사람과 그 머리 위로 피어오르는 대화, 아래 입력줄.
/// 오프닝의 대문 너머로 보이는 정원도 같은 자리를 써서, 대문을 지나도 사람이 움직이지 않는다.
class ConversationStage extends StatelessWidget {
  const ConversationStage({
    super.key,
    required this.header,
    required this.words,
    required this.composer,
  });

  final Widget header;
  final Widget words;
  final Widget composer;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        header,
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
                    child: words,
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
        composer,
      ],
    );
  }
}

/// 오프닝에서 대문 너머로 보이는 정원. 대화창과 같은 자리에 같은 크기의 머리줄과 입력줄을
/// 보이지 않게 깔아 두어, 대화창으로 넘어가는 순간 배경과 사람이 그대로 이어진다.
class ConversationBackdrop extends StatefulWidget {
  const ConversationBackdrop({super.key, required this.sound});

  final SoundController sound;

  @override
  State<ConversationBackdrop> createState() => _ConversationBackdropState();
}

class _ConversationBackdropState extends State<ConversationBackdrop> {
  final _input = TextEditingController();
  final _focus = FocusNode(canRequestFocus: false);

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget hidden(Widget child) => ExcludeSemantics(
      child: ExcludeFocus(
        child: IgnorePointer(child: Opacity(opacity: 0, child: child)),
      ),
    );
    return ConversationTheme(
      child: FogBackground(
        child: ConversationStage(
          header: hidden(
            CallHeader(
              elapsed: () => Duration.zero,
              onHangUp: () {},
              sound: widget.sound,
            ),
          ),
          words: const SizedBox.shrink(),
          composer: hidden(
            Composer(
              controller: _input,
              focusNode: _focus,
              sending: false,
              onSubmit: () {},
              error: null,
              isMock: false,
              listening: false,
              onMic: null,
              preview: true,
            ),
          ),
        ),
      ),
    );
  }
}
