import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../features/books/diary_settings_screen.dart';
import '../features/books/my_books_screen.dart';
import '../features/call/call_screen.dart';
import '../features/garden/gate_screen.dart';
import '../features/preview/story_preview_screen.dart';
import '../models/story.dart';
import '../services/ai_service.dart';
import '../services/analytics.dart';
import '../services/library.dart';
import '../services/memory_recall.dart';
import '../services/sound_service.dart';
import '../services/voice_service.dart';
import '../services/voice_stub.dart';
import '../widgets/paper_page.dart';
import 'theme/colors.dart';
import 'theme/typography.dart';

/// 정원 대문 → 정원 안의 대화 → 오늘의 페이지 → 내 책. 화면 전환과 함께 쓰는 알림.
class CallFlow extends StatefulWidget {
  const CallFlow({
    super.key,
    required this.aiService,
    required this.sound,
    required this.library,
    this.voice = const NoVoice(),
  });

  static const soundOnNotice = '효과음이 켜졌어요.';

  final AiService aiService;
  final SoundController sound;
  final Library library;
  final VoiceService voice;

  @override
  State<CallFlow> createState() => _CallFlowState();
}

class _CallFlowState extends State<CallFlow> {
  bool _inCall = false;

  /// 방금 끝난 통화. 값이 있으면 오늘의 페이지를 보여준다.
  CallDraft? _finished;

  /// 오늘의 페이지에서 뒤로 왔을 때 이어 갈 대화(2026-12-10 사용자 요청). 새 대화면 null.
  CallDraft? _resume;

  /// 대화창을 새로 만들 때마다 바꿔, 이어 가는 대화가 앞 화면의 상태를 물려받지 않게 한다.
  int _callNumber = 0;
  bool _noticeVisible = false;
  Timer? _noticeTimer;

  @override
  void initState() {
    super.initState();
    widget.sound.addListener(_onSoundChanged);
    Analytics.screenView(Analytics.gate);
    // 오프닝이 뜨면 서버에 한 번 알린다. 서버가 그때 로컬 AI 모델을 미리 올려 첫 답이 빨라진다.
    // 결과와 안내는 대화창에서 다시 확인하므로 여기서는 무시한다.
    widget.aiService.checkMockMode().then((_) {}, onError: (_) {});
  }

  @override
  void dispose() {
    widget.sound.removeListener(_onSoundChanged);
    _noticeTimer?.cancel();
    super.dispose();
  }

  void _onSoundChanged() {
    _noticeTimer?.cancel();
    setState(() => _noticeVisible = widget.sound.enabled);
    if (_noticeVisible) {
      _noticeTimer = Timer(
        const Duration(milliseconds: 1100),
        () => setState(() => _noticeVisible = false),
      );
    }
  }

  /// 대화창을 떠난 사이(오늘의 페이지가 늦게 끝난 경우 등) 보관된 페이지가 있으면 이어 붙인다.
  /// 돌아와서 이야기를 더 했으면 붙이지 않고, 오늘의 페이지가 이어서 한 이야기까지 담아 새로 만든다.
  CallDraft _withKeptPage(CallDraft draft) {
    if (draft.page != null) return draft;
    for (final kept in widget.library.drafts) {
      if (kept.sessionId == draft.sessionId &&
          kept.page != null &&
          kept.messages.length == draft.messages.length) {
        return draft.withPage(kept.page!, supportNotice: kept.supportNotice);
      }
    }
    return draft;
  }

  /// 사용자의 말이 있으면 보관하고, 모두 거둬졌으면 지운다.
  void _keep(CallDraft draft) {
    if (draft.hasStory) {
      widget.library.saveDraft(draft);
    } else {
      widget.library.removeDraft(draft.sessionId);
    }
  }

  /// 위에 띄운 화면을 닫고 오프닝으로 돌아왔으면 알린다.
  void _backToGate(void _) {
    if (mounted && !_inCall && _finished == null) {
      Analytics.screenView(Analytics.gate);
    }
  }

  void _openBooks() {
    Analytics.screenView(Analytics.diary);
    Navigator.push<void>(
      context,
      MyBooksScreen.route(
        widget.library,
        widget.aiService,
        onStartRecord: _startFromBooks,
        sound: widget.sound,
      ),
    ).then(_backToGate);
  }

  /// 오프닝의 설정 단추. 다이어리 안의 설정 화면을 그대로 연다.
  void _openSettings() {
    Analytics.screenView(Analytics.settings);
    Navigator.push<void>(
      context,
      DiarySettingsScreen.route(
        widget.library,
        sound: widget.sound,
        backLabel: '오프닝으로',
      ),
    ).then(_backToGate);
  }

  /// 대화창의 사람에게 다가간 끝에서 다이어리를 띄운다. 다이어리가 다 떠오르면
  /// 밑의 화면을 오프닝으로 바꿔 두어, 뒤로 가면 오프닝이 나온다. 대화는 보관해 둔다.
  void _openBooksFromCall(CallDraft draft) {
    _keep(draft);
    final route = MyBooksScreen.route(
      widget.library,
      widget.aiService,
      onStartRecord: _startFromBooks,
      sound: widget.sound,
      fadeIn: true,
    );
    Analytics.screenView(Analytics.diary);
    Navigator.push<void>(context, route).then(_backToGate);
    final animation = route.animation;
    void toGate() {
      if (mounted && _inCall) setState(() => _inCall = false);
    }

    if (animation == null || animation.isCompleted) {
      toGate();
      return;
    }
    void listen(AnimationStatus status) {
      if (status == AnimationStatus.forward) return;
      animation.removeStatusListener(listen);
      toGate();
    }

    animation.addStatusListener(listen);
  }

  /// 다이어리에서 새 기록을 시작한다. 위에 쌓인 화면을 닫고 바로 대화창으로 간다.
  void _startFromBooks() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    Analytics.screenView(Analytics.call);
    setState(() {
      _finished = null;
      _resume = null;
      _callNumber++;
      _inCall = true;
    });
  }

  Widget _buildScreen() {
    final finished = _finished;
    if (finished != null) {
      return _ScreenIn(
        key: const ValueKey('preview'),
        child: StoryPreviewScreen(
          aiService: widget.aiService,
          library: widget.library,
          draft: finished,
          onLeave: () {
            Analytics.screenView(Analytics.gate);
            setState(() => _finished = null);
          },
          // 뒤로 가면 오프닝이 아니라 방금의 대화창으로 돌아간다. 메시지·날짜·그림 테마·적다 만 글과
          // 이 화면에서 만들고 고친 페이지를 그대로 이어 간다.
          onBackToCall: (current) {
            _keep(current);
            Analytics.screenView(Analytics.call);
            setState(() {
              _finished = null;
              _resume = current;
              _callNumber++;
              _inCall = true;
            });
          },
          onSaved: (notice) {
            setState(() => _finished = null);
            _openBooks();
            showNotice(context, notice);
          },
        ),
      );
    }
    if (_inCall) {
      // 대문 애니메이션이 이미 정원을 보여 주며 끝나므로 다시 흰 바탕에서 떠오르게 하지 않는다.
      return KeyedSubtree(
        key: ValueKey('call-$_callNumber'),
        child: CallScreen(
          aiService: widget.aiService,
          sound: widget.sound,
          voice: widget.voice,
          library: widget.library,
          resume: _resume,
          onProgress: (draft) => _keep(_withKeptPage(draft)),
          hasRecordOn: (date, diaryId) =>
              widget.library.recordOn(date, diaryId: diaryId) != null,
          // 답장을 받을 때 이 대화를 저장할 다이어리의 기록 가운데 관련 있는 것만 건넨다.
          recall: (talk, diaryId) => MemoryRecall.find(
            widget.library.recordsIn(diaryId ?? widget.library.defaultDiaryId),
            talk,
          ),
          // 사람을 누르면 다가간 끝에서 다이어리가 떠오른다.
          onOpenDiary: _openBooksFromCall,
          onHangUp: (ended) {
            final draft = _withKeptPage(ended);
            _keep(draft);
            Analytics.screenView(Analytics.todayPage);
            setState(() {
              _inCall = false;
              _finished = draft;
            });
          },
        ),
      );
    }
    return GateScreen(
      sound: widget.sound,
      library: widget.library,
      onEntered: () {
        Analytics.gateOpen();
        Analytics.screenView(Analytics.call);
        setState(() {
          _resume = null;
          _callNumber++;
          _inCall = true;
        });
      },
      onOpenBooks: _openBooks,
      onOpenSettings: _openSettings,
    );
  }

  @override
  Widget build(BuildContext context) {
    // 오프닝에도 안내 팝업이 뜨도록 Scaffold 로 둔다(2026-12-11, ‘임시저장되었어요’).
    return Scaffold(
      backgroundColor: NCColors.pureWhite,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildScreen(),
          Positioned(
            left: 0,
            right: 0,
            bottom: 84,
            child: IgnorePointer(
              child: Center(
                child: _Notice(
                  visible: _noticeVisible,
                  fontFamily: NCFonts.chat,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 새 화면이 살짝 가라앉으며 나타난다.
class _ScreenIn extends StatelessWidget {
  const _ScreenIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 580),
      curve: const Cubic(0.2, 0.8, 0.2, 1),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: 1.015 - 0.015 * t, child: child),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.visible, required this.fontFamily});

  final bool visible;
  final String fontFamily;

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, 0.35),
      duration: const Duration(milliseconds: 250),
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        child: ExcludeSemantics(
          excluding: !visible,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFF382D2C),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Text(
              CallFlow.soundOnNotice,
              style: TextStyle(
                fontFamily: fontFamily,
                fontSize: 12,
                color: NCColors.pureWhite,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
