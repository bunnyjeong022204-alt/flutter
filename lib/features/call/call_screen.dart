import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/typography.dart';
import '../../models/chat_message.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/analytics.dart';
import '../../services/keyboard_inset.dart';
import '../../services/memory_recall.dart';
import '../../services/sound_service.dart';
import '../../services/voice_service.dart';
import '../../services/voice_stub.dart';
import '../../widgets/paper_page.dart';
import '../../services/library.dart';
import '../books/look_editor.dart';
import 'call_controller.dart';
import 'call_header.dart';
import 'composer.dart';
import 'rising_words.dart';
import 'voice_turn.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.aiService,
    required this.sound,
    required this.onProgress,
    required this.onHangUp,
    this.voice = const NoVoice(),
    this.hasRecordOn = _noRecords,
    this.clock = DateTime.now,
    this.onOpenDiary,
    this.recall,
    this.resume,
    this.library,
  });

  static bool _noRecords(DateTime _, String? _) => false;

  static const appendLabel = '추가하기';

  static String appendQuestion(DateTime date) =>
      '이 날짜에는 이미 기록이 있어요. '
      '${date.year}년 ${date.month}월 ${date.day}일 기록에 이어서 추가할까요?';

  static const unsupportedNotice =
      '이 기기에서 기기 안 음성 인식을 쓸 수 없어 마이크를 꺼 두었어요. 글로 적어 주세요.';
  static const downloadQuestion =
      '기기 안에서 한국어를 알아들으려면 브라우저가 한국어 음성 인식 언어팩을 한 번 '
      '내려받아야 해요. 언어팩만 받고, 이 단계에서 말소리는 쓰지 않아요.';
  static const downloadAction = '언어팩 받기';
  static const downloadingNotice = '한국어 음성 인식 언어팩을 받는 중이에요. 그동안 글로 적어도 돼요.';
  static const downloadedNotice = '음성 인식이 준비됐어요. 마이크를 눌러 말해 주세요.';
  static const downloadFailedNotice = '언어팩을 받지 못해 음성 입력을 쓸 수 없어요. 글로 적어 주세요.';
  static const speakOffNotice = '목소리 파일을 받지 못해 답을 소리로 읽지 못했어요. 글로 확인해 주세요.';
  static const speakFailedNotice = '답을 소리로 만들지 못했어요. 글로 확인해 주세요.';
  static const deniedNotice =
      '마이크 권한이 없어 음성 입력을 쓸 수 없어요. 기기 설정에서 허용하거나 글로 적어 주세요.';
  static const noSpeechNotice = '말소리를 듣지 못했어요. 다시 눌러 말하거나 글로 적어 주세요.';
  static const failedNotice = '음성 입력이 멈췄어요. 글로 적어 주세요.';
  static const privacyQuestion =
      '음성 입력은 기기 내 모드로만 처리해요. 웹은 브라우저 기기 내 받아쓰기를, Android는 '
      'Android 기기 내 받아쓰기를 사용해요. 이 기능을 쓸 수 없으면 '
      '온라인 음성 인식으로 넘기지 않아요. 녹음 소리는 일필로 서버로 보내지 않아요.\n\n'
      '말을 멈추고 3초가 지나거나 세 문장 넘게 말하면 들은 글을 바로 보내요. 보내면 대화 글과 관련 기록 일부가 '
      'Render 서버를 거쳐 Google Gemini 무료 등급으로 전송돼 답변에 사용돼요.';
  static const privacyAction = '음성으로 말하기';

  /// 이번에 앱을 연 동안 음성 안내에 동의했는지. 새로 열면 다시 묻는다.
  static bool privacyAccepted = false;

  final AiService aiService;
  final SoundController sound;

  /// 저장된 기록에서 지금 대화와 관련 있는 것을 고른다. 답장을 받을 때 문맥으로 건넨다.
  final List<MemorySnippet> Function(
    List<ChatMessage> conversation,
    String? diaryId,
  )?
  recall;

  /// 받아쓰기와 읽어 주기. 음성으로 보낸 말에 온 답만 소리 내어 읽는다.
  final VoiceService voice;

  /// 사용자의 말이 달라질 때마다 부른다. 통화 중에 화면이 닫혀도 내용이 남는다.
  final ValueChanged<CallDraft> onProgress;

  /// '페이지 만들기'를 누르면 그때까지의 대화를 넘긴다. 저장은 오늘의 페이지에서 한다.
  final ValueChanged<CallDraft> onHangUp;

  /// 이 날짜에 저장한 기록이 있는지. 날짜를 고를 때 이어 쓸지 묻는 데 쓴다.
  /// 이 다이어리([diaryId], 없으면 기본 다이어리)에 이 날짜의 기록이 있는지.
  final bool Function(DateTime date, String? diaryId) hasRecordOn;
  final DateTime Function() clock;

  /// 언덕 위의 사람을 누르면 사람 쪽으로 크게 다가간 뒤 부른다. 다이어리를 연다.
  /// 다이어리에서 뒤로 가면 오프닝으로 간다.
  final ValueChanged<CallDraft>? onOpenDiary;

  /// 오늘의 페이지에서 돌아왔을 때 이어 갈 대화. 없으면 새 대화다.
  final CallDraft? resume;

  /// 모양 메뉴(캐릭터·대화창 배경)가 고른 값을 저장할 곳. 없으면 아이콘을 눌러도 열지 않는다.
  final Library? library;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> with TickerProviderStateMixin {
  late final CallController _call = CallController(
    widget.aiService,
    recall: widget.recall,
    resume: widget.resume,
    // 새 대화는 대화창에서 마지막으로 고른 다이어리로 시작한다(2026-12-10 사용자 결정).
    diaryId: widget.library?.chatDiaryId,
  );

  /// 돌아왔으면 적다 만 글도 입력줄에 되살린다.
  late final _input = TextEditingController(text: widget.resume?.typing);
  final _inputFocus = FocusNode();

  /// 마이크를 눌러 받아쓰는 중인지. 같은 대화와 세션을 그대로 쓴다.
  bool _listening = false;

  /// 받아쓰는 동안 지금까지 들은 글.
  String _heard = '';

  /// 말이 멈춘 뒤 받아쓰기를 끝내는 시계.
  Timer? _silence;

  /// 받아쓰기가 끝난 까닭(통계용): silence·sentences, 없으면 manual.
  String? _endReason;

  /// 입력창의 글이 받아쓰기로 들어왔는지. 그렇게 보낸 말의 답은 읽어 준다.
  bool _spoken = false;

  /// 음성 입력이 안 될 때 입력줄 아래에 띄우는 안내. 대화창에는 알림 띠가 없다.
  String? _voiceNotice;

  /// 기기 안 받아쓰기 상태. 확인하기 전에는 쓸 수 없는 것으로 둔다.
  ListenSupport _mic = ListenSupport.unsupported;

  /// 기기 안 읽어 주기(Supertonic) 파일이 있는지.
  bool _canSpeak = false;

  /// 대문을 지나 들어온 뒤, 머리줄·대화·입력줄이 제자리에 자리 잡는 움직임.
  late final AnimationController _arrive = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  /// 사람을 눌렀을 때 사람 쪽으로 다가가는 움직임.
  late final AnimationController _zoom = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
    reverseDuration: const Duration(milliseconds: 450),
  );
  final _stage = GlobalKey();
  final _figure = GlobalKey();

  /// 확대의 중심(사람의 가운데)과 사람이 화면을 채우는 배율.
  Offset _zoomAt = Offset.zero;
  double _zoomScale = 1;

  @override
  void initState() {
    super.initState();
    _call.addListener(_keepProgress);
    _call.checkServer();
    _checkVoice();
  }

  Future<void> _checkVoice() async {
    final mic = await widget.voice.checkListening();
    final speak = await widget.voice.checkSpeaking();
    if (!mounted) return;
    setState(() {
      _mic = mic;
      _canSpeak = speak;
    });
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
    // 듣던 것을 멈추며 들은 글이 넘어와도, 닫히는 화면은 다시 그리지 않는다.
    _closing = true;
    _silence?.cancel();
    widget.voice.stopListening();
    widget.voice.stopSpeaking();
    _arrive.dispose();
    _zoom.dispose();
    _refocus?.cancel();
    _call.dispose();
    _input.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  /// 마지막으로 보관한 말의 수.
  late int _kept =
      widget.resume?.messages.length ?? CallController.openingLines.length;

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
      if (spoken && last.role == ChatRole.assistant) _readAloud(last.text);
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

  /// 말로 보낸 이야기의 답을 기기 안 목소리로 읽는다. 안 되면 글로 보라고 알린다.
  Future<void> _readAloud(String text) async {
    if (!_canSpeak) {
      Analytics.voiceReply('unavailable');
      setState(() => _voiceNotice = CallScreen.speakOffNotice);
      return;
    }
    final ok = await widget.voice.speak(text);
    Analytics.voiceReply(ok ? 'played' : 'failed');
    if (!ok && mounted) {
      setState(() => _voiceNotice = CallScreen.speakFailedNotice);
    }
  }

  /// 언어팩을 받게 하고, 받는 동안 글을 쓸 수 있게 둔다.
  Future<void> _installListening() async {
    final ok = await confirmAction(
      context,
      message: CallScreen.downloadQuestion,
      action: CallScreen.downloadAction,
    );
    if (!ok || !mounted) return;
    setState(() {
      _mic = ListenSupport.downloading;
      _voiceNotice = CallScreen.downloadingNotice;
    });
    final ready = await widget.voice.installListening();
    final mic = await widget.voice.checkListening();
    if (!mounted) return;
    setState(() {
      _mic = ready ? ListenSupport.ready : mic;
      _voiceNotice = ready
          ? CallScreen.downloadedNotice
          : mic == ListenSupport.downloading
          ? CallScreen.downloadingNotice
          : CallScreen.downloadFailedNotice;
    });
  }

  /// 마이크를 누르면 받아쓰기를 시작하고, 다시 누르면 멈춘다.
  /// 말이 [VoiceTurn.silence] 동안 멈추거나 [VoiceTurn.maxSentences] 문장이 되면 저절로 멈춘다.
  /// 멈추면 들은 글을 바로 보낸다.
  Future<void> _toggleMic() async {
    if (_listening) {
      widget.voice.stopListening();
      return;
    }
    if (_mic == ListenSupport.downloading) {
      final mic = await widget.voice.checkListening();
      if (!mounted) return;
      setState(() {
        _mic = mic;
        if (mic != ListenSupport.ready) {
          _voiceNotice = CallScreen.downloadingNotice;
        }
      });
    }
    switch (_mic) {
      case ListenSupport.unsupported:
        setState(() => _voiceNotice = CallScreen.unsupportedNotice);
        return;
      case ListenSupport.needsDownload:
        await _installListening();
        return;
      case ListenSupport.downloading:
        return;
      case ListenSupport.ready:
        break;
    }
    if (!mounted) return;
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
    // 누른 순간에 소리 장치를 열고 목소리 모델을 미리 불러, 답이 오면 바로 읽게 한다.
    if (_canSpeak) widget.voice.prepareSpeaking();
    _inputFocus.unfocus();
    setState(() {
      _listening = true;
      _heard = '';
      _voiceNotice = null;
    });
    _endReason = null;
    Analytics.voiceStart();
    widget.voice.listen(
      onText: (text) {
        if (!mounted || !_listening) return;
        setState(() => _heard = text);
        _silence?.cancel();
        if (text.trim().isEmpty) return;
        if (VoiceTurn.enough(text)) {
          _endReason = 'sentences';
          widget.voice.stopListening();
        } else {
          _silence = Timer(VoiceTurn.silence, () {
            _endReason = 'silence';
            widget.voice.stopListening();
          });
        }
      },
      onDone: _heardAll,
    );
  }

  bool _closing = false;

  void _heardAll(String text, VoiceError? error) {
    _silence?.cancel();
    if (!mounted || _closing) return;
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
      Analytics.voiceSent(_endReason ?? 'manual');
      _submit();
      return;
    }
    if (error != null) {
      Analytics.voiceError(error.name);
      if (error == VoiceError.unsupported) _mic = ListenSupport.unsupported;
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

  /// 기록할 날짜를 고른다. 이미 기록이 있는 날이면 이어 쓸지 먼저 묻는다.
  Future<void> _pickDate() async {
    final lastDate = DateUtils.dateOnly(widget.clock());
    var initialDate = _call.diaryDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: lastDate,
      helpText: CallHeader.dateHelp,
    );
    if (selected == null || !mounted) return;
    if (DateUtils.isSameDay(selected, _call.diaryDate)) return;
    final hasRecord = widget.hasRecordOn(selected, _call.diaryId);
    if (hasRecord) {
      final append = await confirmAction(
        context,
        message: CallScreen.appendQuestion(selected),
        action: CallScreen.appendLabel,
      );
      if (!append || !mounted) return;
    }
    // 여기서 '추가하기'를 골랐으면 저장할 때 다시 묻지 않는다.
    _call.chooseDate(selected, appendConfirmed: hasRecord);
    Analytics.dateChanged(append: hasRecord);
    _keepChoices();
  }

  /// 연필 아이콘 패널: 캐릭터, 대화창 배경, 이번 기록을 저장할 다이어리(2026-12-10 사용자 요청).
  /// 캐릭터·배경은 설정의 ‘모양 바꾸기’와 같은 것이라 고르면 바로 저장된다.
  Future<void> _openLook() async {
    final library = widget.library;
    if (library == null) return;
    _inputFocus.unfocus();
    await showLookSheet(
      context,
      library,
      diaryId: _call.diaryId ?? library.defaultDiaryId,
      onDiary: _chooseDiary,
    );
  }

  /// 저장할 다이어리를 바꾼다. 아직 저장하지 않은 이 대화의 초안만 새 다이어리를 가리키고,
  /// 다음 대화도 이 다이어리로 시작하도록 기억한다. 이미 저장된 기록은 그대로다.
  void _chooseDiary(String id) {
    _call.chooseDiary(id);
    widget.library?.setChatDiary(id);
    _keepChoices();
  }

  /// 날짜를 바꾼 것도 보관한다. 남긴 말이 없으면 보관할 것이 없다.
  void _keepChoices() {
    final draft = _call.snapshot();
    if (draft.hasStory) widget.onProgress(draft);
  }

  /// 사람 쪽으로 크게 다가가며 다이어리로 넘어간다.
  Future<void> _openDiary() async {
    final open = widget.onOpenDiary;
    if (open == null || _zoom.isAnimating || _zoom.value > 0) return;
    final stage = _stage.currentContext?.findRenderObject() as RenderBox?;
    final figure = _figure.currentContext?.findRenderObject() as RenderBox?;
    if (stage != null && figure != null) {
      _zoomAt = stage.globalToLocal(
        figure.localToGlobal(figure.size.center(Offset.zero)),
      );
      // 사람의 키가 화면 높이를 넘도록 키운다.
      _zoomScale = (stage.size.height * 1.15 / figure.size.height).clamp(
        3.0,
        14.0,
      );
    }
    _inputFocus.unfocus();
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _zoom.animateTo(1, curve: Curves.easeInCubic);
    }
    if (!mounted) return;
    widget.voice.stopListening();
    widget.voice.stopSpeaking();
    open(_call.snapshot());
  }

  /// 사람의 가운데를 중심으로 키우면서 그 자리를 화면 가운데로 옮긴다.
  Widget _zoomed(Widget child) {
    // 확대하지 않을 때도 같은 모양을 두어 입력창 같은 상태가 다시 만들어지지 않게 한다.
    final t = _zoom.value;
    final size =
        (_stage.currentContext?.findRenderObject() as RenderBox?)?.size;
    final center = size == null ? _zoomAt : size.center(Offset.zero);
    final to = Offset.lerp(_zoomAt, center, t)!;
    final scale = 1 + (_zoomScale - 1) * t;
    return Transform(
      transform: Matrix4.identity()
        ..translateByDouble(to.dx, to.dy, 0, 1)
        ..scaleByDouble(scale, scale, 1, 1)
        ..translateByDouble(-_zoomAt.dx, -_zoomAt.dy, 0, 1),
      child: child,
    );
  }

  void _hangUp() {
    widget.voice.stopListening();
    widget.voice.stopSpeaking();
    widget.sound.playConnection();
    // 적다 만 글도 넘겨, 오늘의 페이지에서 돌아오면 입력줄에 되살린다.
    final draft = _call.snapshot(typing: _input.text);
    Analytics.callEnded(
      draft.messages.where((m) => m.role == ChatRole.user).length,
    );
    widget.onHangUp(draft);
  }

  @override
  Widget build(BuildContext context) {
    return ConversationTheme(
      child: FogBackground(
        child: ListenableBuilder(
          listenable: _call,
          builder: (context, _) => AnimatedBuilder(
            animation: Listenable.merge([_arrive, _zoom]),
            builder: (context, _) => _zoomed(_buildChat()),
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
    // 화면 키보드가 올라오면 입력줄을 그 위로 올려, 쓰는 글이 보이게 한다(2026-12-07 사용자 요청).
    return ValueListenableBuilder<double>(
      valueListenable: KeyboardInset.value,
      builder: (context, browserInset, stage) => Padding(
        padding: EdgeInsets.only(
          bottom: math.max(
            MediaQuery.viewInsetsOf(context).bottom,
            browserInset,
          ),
        ),
        child: stage,
      ),
      child: _stageView(header, words, composer),
    );
  }

  Widget _stageView(double header, double words, double composer) {
    return ConversationStage(
      key: _stage,
      figureKey: _figure,
      onFigureTap: widget.onOpenDiary == null ? null : _openDiary,
      header: Opacity(
        opacity: header,
        child: Transform.translate(
          offset: Offset(0, -10 * (1 - header)),
          child: CallHeader(
            date: _call.diaryDate,
            onPickDate: _pickDate,
            onLook: _openLook,
            onMakePage: _hangUp,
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
            micAvailable: _mic != ListenSupport.unsupported,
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
    this.onFigureTap,
    this.figureKey,
  });

  final Widget header;
  final Widget words;
  final Widget composer;

  /// 언덕 위의 사람을 누르면 부른다. 없으면 사람은 그림일 뿐이다.
  final VoidCallback? onFigureTap;

  /// 사람을 누르는 자리에 단다. 확대할 중심을 찾는 데 쓴다.
  final Key? figureKey;

  static const figureLabel = '다이어리 열기';

  /// 누르는 자리: 캐릭터 그림 전체([StandingFigure.design] 기준).
  static const person = StandingFigure.character;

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
                  if (onFigureTap case final onTap?) _personTarget(box, onTap),
                ],
              );
            },
          ),
        ),
        composer,
      ],
    );
  }

  /// 사람 위에만 누르는 자리를 둔다. 언덕과 바위는 눌리지 않는다.
  Widget _personTarget(BoxConstraints box, VoidCallback onTap) {
    final unit = box.maxWidth / StandingFigure.design.width;
    final figureTop = box.maxHeight - StandingFigure.design.height * unit;
    return Positioned(
      left: person.left * unit,
      top: figureTop + person.top * unit,
      width: person.width * unit,
      height: person.height * unit,
      child: Semantics(
        button: true,
        label: figureLabel,
        excludeSemantics: true,
        child: GestureDetector(
          key: figureKey,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: const MouseRegion(cursor: SystemMouseCursors.click),
        ),
      ),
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
              date: DateTime.now(),
              onPickDate: () {},
              onLook: () {},
              onMakePage: () {},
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
