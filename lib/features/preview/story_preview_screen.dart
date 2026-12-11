import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/chat_message.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/analytics.dart';
import '../../services/library.dart';
import '../../widgets/open_book.dart';
import '../books/diary_book_screen.dart' show StyleSwitch;
import '../../widgets/action_pill.dart';
import '../../widgets/paper_page.dart';
import '../../widgets/picture_download_button.dart';
import '../decorate/decorate_sheet.dart';
import 'ai_picture.dart';
import 'picture_choice_sheet.dart';

/// 통화가 끝난 뒤: 글과 그림을 만들어 보여주고, 고쳐서 저장한다.
class StoryPreviewScreen extends StatefulWidget {
  const StoryPreviewScreen({
    super.key,
    required this.aiService,
    required this.library,
    required this.draft,
    required this.onLeave,
    required this.onSaved,
    this.onBackToCall,
    this.clock = DateTime.now,
  });

  static const loadingText = '오늘의 페이지를 만들고 있어요.';
  static const emptyText = '남긴 이야기가 없어 페이지를 만들지 않았어요.';
  static const mockNote = '임시 페이지예요. 실제 AI가 아니라, 말한 문장을 그대로 잇고 낱말로 그림을 골랐어요.';

  /// 임시 보관과 다이어리 저장을 구분하는 안내(2026-12-10 사용자 요청).
  static const keptNote = '‘다이어리에 저장’을 눌러야 다이어리에 들어가요. 임시 보관은 다이어리 저장이 아니에요.';
  static const resumeNote = '임시 보관한 페이지는 “다이어리”의 만들다 만 페이지에서 이어서 만들 수 있어요.';

  /// 임시 보관을 마쳤다는 안내(2026-12-11 사용자 요청으로 문구 변경).
  static const keptStatus = '임시저장되었어요';
  static const keptMemoryStatus = '임시저장되었어요. 앱을 닫으면 사라져요';
  static const keepingStatus = '임시 보관하는 중…';
  static const keepFailedStatus = '임시 보관하지 못했어요. 다이어리에 저장하기 전에 이 화면을 닫지 마세요';
  static const notKeptStatus = '아직 다이어리에 저장하지 않았어요';
  static const saveLabel = '다이어리에 저장';
  static const makePictureLabel = '그림 만들기';
  static const noPictureNote =
      '설정에서 ‘오늘의 페이지 그림’을 꺼 두어 그림 없이 만들었어요. 저장한 뒤 다이어리에서 그림을 만들 수 있어요.';
  static const dateLabel = '날짜';
  static const redrawLabel = '그림 다시 만들기';
  static const discardLabel = '저장하지 않고 버리기';
  static const retryLabel = '다시 시도';
  static const leaveLabel = '오프닝으로';

  /// 오프닝으로 나갈 때 띄우는 안내(2026-12-11 사용자 요청).
  static const keptNotice = '임시저장되었어요';
  static const backToCallLabel = '대화로 돌아가기';
  static const saveFailed = '저장하지 못했어요. 이 화면을 닫지 말고 다시 시도해 주세요.';
  static const emptyBodyNotice = '본문을 적어 주세요.';
  static const appendLabel = '추가하기';
  static const choosePictureLabel = '그림 고르기';
  static const samePictureHint =
      '이 날짜에는 이미 그림이 있어요. 날짜마다 그림은 한 장이라, 고른 그림만 남아요. '
      '‘그림 고르기’에서 새 그림을 볼 수 있어요.';
  static const savedNotice = '저장했어요. 다이어리에 담겼어요.';
  static const appendedNotice = '기존 기록에 이어서 추가했어요.';
  static const appendTooLong = '이어 붙이면 본문이 너무 길어요. 이 페이지의 본문을 줄여 주세요.';

  static String appendQuestion(DateTime date) =>
      '이 날짜에는 이미 기록이 있어요. '
      '${date.year}년 ${date.month}월 ${date.day}일 기록에 이어서 추가할까요?';

  final AiService aiService;
  final Library library;
  final CallDraft draft;
  final VoidCallback onLeave;

  /// 저장한 뒤 보여 줄 안내와 함께 부른다(새 기록 또는 이어 붙임).
  final ValueChanged<String> onSaved;

  /// 뒤로 가면 방금의 대화창으로 돌아간다(2026-12-10 사용자 요청). 지금 보이는 초안(고친 글·그림 포함)을
  /// 넘긴다. 없으면 [onLeave] 로 나간다(다이어리에서 이어 만들 때).
  final ValueChanged<CallDraft>? onBackToCall;
  final DateTime Function() clock;

  @override
  State<StoryPreviewScreen> createState() => _StoryPreviewScreenState();
}

class _StoryPreviewScreenState extends State<StoryPreviewScreen> {
  late CallDraft _draft = widget.draft;
  final _title = TextEditingController();
  final _body = TextEditingController();
  String? _error;
  bool _drawing = false;
  bool _saving = false;

  /// 이 초안을 이 브라우저에 임시 보관했는지. 보관에 성공했다고 확인했을 때만 [_KeepState.kept] 다.
  _KeepState _keepState = _KeepState.unknown;

  /// 마지막으로 보관하려던 초안. 늦게 끝난 앞의 보관 결과가 새 결과를 덮지 않게 한다.
  CallDraft? _keeping;

  /// 지금 초안을 임시 보관하고, 실제로 저장됐을 때만 ‘임시 보관됨’을 보여 준다.
  Future<bool> _keepDraft() async {
    final draft = _draft;
    _keeping = draft;
    if (mounted) setState(() => _keepState = _KeepState.keeping);
    final ok = await widget.library.saveDraft(draft);
    if (mounted && identical(_keeping, draft)) {
      setState(() => _keepState = ok ? _KeepState.kept : _KeepState.failed);
    }
    return ok;
  }

  void _back() {
    final back = widget.onBackToCall;
    if (back == null) {
      widget.onLeave();
      return;
    }
    final page = _draft.page;
    // 고친 글을 담아 돌려준다. 페이지를 아직 만들지 못했으면 대화만 넘긴다.
    back(
      page == null
          ? _draft
          : _draft.withPage(
              page.copyWith(title: _title.text, body: _body.text),
            ),
    );
  }

  /// 오프닝으로 바로 나간다(2026-12-11 사용자 요청). 이야기가 있으면 고친 글까지 임시 보관한다.
  Future<void> _toOpening() async {
    if (_saving) return;
    final page = _draft.page;
    if (page != null) {
      _draft = _draft.withPage(
        page.copyWith(title: _title.text, body: _body.text),
      );
    }
    final kept = _draft.hasStory && await widget.library.saveDraft(_draft);
    if (!mounted) return;
    if (kept) showNotice(context, StoryPreviewScreen.keptNotice);
    widget.onLeave();
  }

  /// 사용자가 고른 그림과, 그때의 날짜. 날짜가 바뀌면 다시 기본(기존 그림)이다.
  PictureChoice? _chosen;
  DateTime? _chosenOn;

  /// 고른 날짜에 이미 저장한 기록. 있으면 그림을 둘 중 하나로 고른다.
  /// 이 대화를 저장할 다이어리(2026-12-10 사용자 결정). 초안에 다이어리가 없거나(예전 초안)
  /// 그 다이어리가 지워졌으면 기존 기록을 담은 기본 다이어리다.
  String get _diaryId {
    final id = _draft.diaryId;
    return id != null && widget.library.diaryById(id) != null
        ? id
        : widget.library.defaultDiaryId;
  }

  /// 같은 다이어리에서 이 날짜의 기록. 다른 다이어리의 같은 날짜 기록과는 상관없다.
  DailyRecord? get _sameDay =>
      widget.library.recordOn(_draft.targetDate, diaryId: _diaryId);

  /// 이 날짜에 남길 그림. 고르지 않았으면 기존 그림을 그대로 둔다(덮어쓰지 않는다).
  PictureChoice get _pictureChoice =>
      _chosenOn != null && dateKey(_chosenOn!) == dateKey(_draft.targetDate)
      ? _chosen!
      : PictureChoice.existing;

  void _choose(PictureChoice choice) {
    _chosen = choice;
    _chosenOn = _draft.targetDate;
  }

  /// 기존 그림과 새 그림을 미리 보고 고른다. 고른 그림이 화면에 보이고, 그 그림만 저장된다.
  Future<void> _choosePicture() async {
    final existing = _sameDay;
    final fresh = _draft.page;
    if (existing == null || fresh == null || fresh.noPicture) return;
    final picked = await showPictureChoice(
      context,
      existing: existing.page,
      fresh: fresh,
      current: _pictureChoice,
    );
    if (picked == null || !mounted) return;
    setState(() => _choose(picked));
  }

  @override
  void initState() {
    super.initState();
    final page = _draft.page;
    if (page != null) {
      _fill(page);
      // 넘겨받은 초안이 보관됐는지 확인한다. 확인하기 전에는 보관됐다고 쓰지 않는다.
      _keepDraft();
    } else if (_draft.hasStory) {
      _create();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _fill(StoryPage page) {
    _title.text = page.title;
    _body.text = page.body;
  }

  Future<void> _create() async {
    setState(() => _error = null);
    try {
      final made = await widget.aiService.createPage(
        _draft.sessionId,
        _draft.messages,
      );
      final title = made.title.trim().isEmpty
          ? defaultTitle
          : made.title.trim();
      var scene = made.scene;
      var isMock = made.isMock;
      // 설정에서 오늘의 페이지 그림 만들기를 껐으면 그림 없이 글만 만든다(2026-12-10 사용자 요청).
      final picture = widget.library.todayPictureOn;
      // 대화 중에 고른 그림 테마가 있으면 그 조건으로 장면을 다시 고른다.
      // 실패하면 기본 장면을 그대로 둔다.
      if (_draft.theme case final theme? when picture) {
        try {
          final themed = await widget.aiService.createScene(
            _draft.sessionId,
            title,
            made.body,
            decor: theme,
          );
          scene = themed.scene;
          isMock = isMock || themed.isMock;
        } on AiException {
          // 테마는 오늘의 페이지에서 '그림 다시 만들기'로 다시 고를 수 있다.
        }
      }
      final page = StoryPage(
        // 제목을 받지 못해도 글은 버리지 않는다.
        title: title,
        body: made.body,
        scene: scene,
        seed: 0,
        isMock: isMock,
        noPicture: !picture,
      );
      final draft = _draft.withPage(page, supportNotice: made.supportNotice);
      // 화면을 이미 나갔어도 만든 페이지는 보관해 다시 만들지 않는다.
      if (!mounted) {
        // 그사이 대화로 돌아가 더 이야기했으면 옛 대화로 만든 페이지는 붙이지 않는다.
        final stillKept = widget.library.drafts.any(
          (d) =>
              d.sessionId == draft.sessionId &&
              d.messages.length == draft.messages.length,
        );
        if (stillKept) await widget.library.saveDraft(draft);
        return;
      }
      Analytics.pageGenerated(mock: isMock);
      setState(() {
        _draft = draft;
        _fill(page);
      });
      await _keepDraft();
      if (!mounted) return;
      // 그림 테마의 자유 요청에서 그리지 못한 것은 페이지를 만든 때에 한 번만 알린다.
      if (picture && scene.unmet.isNotEmpty) {
        showNotice(context, wishUnmetText(scene.unmet));
      }
      // 오늘의 페이지 그림을 켜 두었으면 AI 그림을 만든다(2026-12-11 사용자 결정).
      // 꺼 두었으면 그림 요청을 보내지 않는다.
      if (picture) await _aiPicture();
    } on AiException catch (e) {
      Analytics.pageGenerateFailed();
      if (mounted) setState(() => _error = e.message);
    }
  }

  /// 고친 글도 바로 보관한다.
  void _keepEdits() {
    final page = _draft.page;
    if (page == null) return;
    _draft = _draft.withPage(
      page.copyWith(title: _title.text, body: _body.text),
    );
    _keepDraft();
  }

  Future<void> _chooseDiaryDate() async {
    final lastDate = DateUtils.dateOnly(widget.clock());
    var initialDate = _draft.targetDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: lastDate,
      helpText: StoryPreviewScreen.dateLabel,
    );
    if (selected == null || !mounted) return;
    setState(() => _draft = _draft.withDiaryDate(selected));
    final saved = await _keepDraft();
    if (!saved && mounted) showNotice(context, '날짜를 보관하지 못했어요.');
  }

  /// 이 페이지의 화풍만 바꾼다. 장면은 그대로라 서버를 부르지 않는다.
  void _setStyle(PictureStyle style) {
    final page = _draft.page;
    if (page == null || page.style == style) return;
    setState(() {
      // 새 그림을 손보면 새 그림을 남기려는 것이다.
      if (_sameDay != null) _choose(PictureChoice.fresh);
      _draft = _draft.withPage(page.copyWith(style: style));
    });
    _keepDraft();
  }

  /// 꾸미기 패널에서 조건을 고르고 미리 본 뒤, 적용했을 때만 바꾼다.
  Future<void> _redraw() async {
    final page = _draft.page!;
    setState(() => _drawing = true);
    try {
      final picked = await showDecorateSheet(
        context,
        style: page.style,
        seed: page.seed,
        // 대화창에서 고른 그림 테마에서 시작한다. 따로 두는 테마는 없다.
        initial: _draft.theme,
        draw: (choices) => widget.aiService.createScene(
          _draft.sessionId,
          _title.text,
          _body.text,
          decor: choices,
        ),
      );
      if (!mounted || picked == null) return;
      // 그릴 수 없는 요청뿐이면 그림을 바꾸지 않고, 안내를 한 번 보여 준다.
      if (picked.scene.unmet.isNotEmpty) {
        showNotice(context, wishUnmetText(picked.scene.unmet));
      }
      if (picked.scene.blocked) return;
      setState(() {
        if (_sameDay != null) _choose(PictureChoice.fresh);
        _draft = _draft.withPage(
          _draft.page!.copyWith(
            scene: picked.scene,
            seed: picked.seed,
            isMock: _draft.page!.isMock || picked.isMock,
            noPicture: false,
          ),
        );
      });
      Analytics.pictureRedrawn();
      await _keepDraft();
    } finally {
      if (mounted) setState(() => _drawing = false);
    }
    // 고른 장면으로 AI 그림을 새로 만든다.
    if (mounted) await _aiPicture();
  }

  /// 지금 글과 장면으로 AI 그림을 만들어 이 초안에 붙인다. 실패하거나 그만두면 지금 그림을 그대로 둔다.
  Future<void> _aiPicture() async {
    final maker = AiPicture.makerOf(widget.aiService);
    final page = _draft.page;
    if (maker == null ||
        page == null ||
        page.noPicture ||
        !widget.library.todayPictureOn) {
      return;
    }
    setState(() => _drawing = true);
    try {
      final result = await makeAiPicture(
        context,
        maker: maker,
        library: widget.library,
        sessionId: _draft.sessionId,
        diaryId: _diaryId,
        date: _draft.targetDate,
        title: _title.text.trim().isEmpty ? defaultTitle : _title.text.trim(),
        body: _body.text,
        scene: page.scene,
        keepsCurrent: page.imageId != null,
      );
      final id = result.imageId;
      final current = _draft.page;
      if (!mounted || id == null || current == null) {
        if (id != null) await widget.library.discardPicture(id);
        if (mounted && result.notice != null) {
          showNotice(context, result.notice!);
        }
        return;
      }
      setState(() {
        if (_sameDay != null) _choose(PictureChoice.fresh);
        _draft = _draft.withPage(
          current.copyWith(imageId: id, noPicture: false),
        );
      });
      final kept = await _keepDraft();
      if (mounted) {
        showNotice(
          context,
          kept
              ? AiPicture.doneNotice
              : '그림을 만들었지만 임시 보관하지 못했어요. 이 화면을 닫기 전에 다이어리에 저장해 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => _drawing = false);
    }
  }

  /// 내려받을 쪽: 지금 보이는 그림과 지금 고친 글. 같은 날짜의 기록이 있으면 그 꾸밈도 담는다.
  DailyRecord? _pageForDownload(StoryPage? shown) {
    final page = _draft.page;
    if (shown == null || page == null) return null;
    final now = widget.clock();
    final picture = page.copyWith(
      title: _title.text.trim().isEmpty ? defaultTitle : _title.text.trim(),
      body: _body.text.trim(),
      scene: shown.scene,
      seed: shown.seed,
      style: shown.style,
      noPicture: shown.noPicture,
      imageId: shown.imageId,
      clearImage: shown.imageId == null,
    );
    final base = DailyRecord(
      id: 'record_${_draft.sessionId}',
      date: _draft.targetDate,
      page: picture,
      conversation: _draft.messages,
      updatedAt: now,
      createdAt: now,
      diaryId: _diaryId,
    );
    final existing = _sameDay;
    if (existing == null) return base;
    return DailyRecord(
      id: existing.id,
      date: existing.date,
      page: picture,
      conversation: _draft.messages,
      updatedAt: now,
      createdAt: existing.createdAt,
      journal: existing.journal,
      pictureDecor: existing.pictureDecor,
      pageDecor: existing.pageDecor,
      diaryId: existing.diaryId,
    );
  }

  /// 이 날짜에 기록이 있으면 이어 붙일지 묻는다. 새 기록을 따로 만들거나 기존 기록을 덮지 않는다.
  Future<void> _save() async {
    // 제목을 비워 두면 글을 잃지 않도록 기본 제목으로 저장한다.
    final title = _title.text.trim().isEmpty
        ? defaultTitle
        : _title.text.trim();
    final body = _body.text.trim();
    if (body.isEmpty) {
      showNotice(context, StoryPreviewScreen.emptyBodyNotice);
      return;
    }
    final existing = _sameDay;
    if (existing != null) {
      await _appendTo(existing, body);
      return;
    }
    setState(() => _saving = true);
    final now = widget.clock();
    final saved = await widget.library.save(
      DailyRecord(
        id: 'record_${_draft.sessionId}',
        date: _draft.targetDate,
        page: _draft.page!.copyWith(title: title, body: body),
        conversation: _draft.messages,
        updatedAt: now,
        createdAt: now,
        diaryId: _diaryId,
      ),
    );
    await _finish(saved, StoryPreviewScreen.savedNotice);
  }

  Future<void> _appendTo(DailyRecord existing, String body) async {
    // 대화창에서 이 날짜를 고를 때 이미 '추가하기'를 골랐으면 다시 묻지 않는다.
    if (!_draft.appendConfirmedFor(existing.date)) {
      final add = await confirmAction(
        context,
        message: StoryPreviewScreen.appendQuestion(existing.date),
        action: StoryPreviewScreen.appendLabel,
      );
      if (!add || !mounted) return;
    }
    // 묻는 사이 지워졌거나 바뀌었을 수 있어 지금의 기록에 잇는다.
    final current = widget.library.recordById(existing.id);
    if (current == null) {
      showNotice(context, StoryPreviewScreen.saveFailed);
      return;
    }
    final appended = current.appended(
      body: body,
      // 일지의 '내 원문만' 보기에 들어갈 사용자의 말. AI 답은 넣지 않는다.
      original: [
        for (final m in _draft.messages)
          if (m.role == ChatRole.user && m.text.trim().isNotEmpty)
            m.text.trim(),
      ].join('\n'),
      at: widget.clock(),
    );
    // 날짜마다 그림은 한 장이다. 새 그림을 골랐으면 그 그림으로 바꾸고, 글은 그대로 잇는다.
    final fresh = _draft.page;
    final next =
        _pictureChoice == PictureChoice.fresh &&
            fresh != null &&
            !fresh.noPicture
        ? appended.withPage(
            appended.page.copyWith(
              scene: fresh.scene,
              seed: fresh.seed,
              style: fresh.style,
              isMock: appended.page.isMock || fresh.isMock,
              // 한 기록에는 그림 한 장: 새 그림의 AI 그림(없으면 털실 그림)으로 바꾼다.
              // 앞의 AI 그림은 바꾼 기록이 저장된 뒤에야 치워진다.
              imageId: fresh.imageId,
              clearImage: fresh.imageId == null,
            ),
            appended.updatedAt,
          )
        : appended;
    if (next.page.body.length > maxBodyLength) {
      showNotice(context, StoryPreviewScreen.appendTooLong);
      return;
    }
    setState(() => _saving = true);
    await _finish(
      await widget.library.save(next),
      StoryPreviewScreen.appendedNotice,
    );
  }

  Future<void> _finish(bool saved, String notice) async {
    if (saved) await widget.library.removeDraft(_draft.sessionId);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      Analytics.pageCreated();
      widget.onSaved(notice);
    } else {
      showNotice(context, StoryPreviewScreen.saveFailed);
    }
  }

  Future<void> _discard() async {
    final ok = await confirmAction(
      context,
      message: '이 대화와 만든 페이지를 지울까요? 되돌릴 수 없어요.',
      action: '버리기',
      danger: true,
    );
    if (!ok) return;
    Analytics.pageDiscarded();
    await widget.library.removeDraft(_draft.sessionId);
    if (mounted) widget.onLeave();
  }

  @override
  Widget build(BuildContext context) {
    final page = _draft.page;
    final sameDay = page == null ? null : _sameDay;
    // 그림 없이 만든 새 페이지는 같은 날짜의 기존 그림과 견주지 않는다. 기존 그림이 그대로 남는다.
    final freshPicture = page != null && !page.noPicture;
    final keepExisting =
        sameDay != null &&
        (_pictureChoice == PictureChoice.existing || !freshPicture);
    // 화면의 그림이 곧 저장될 그림이다.
    final shown = keepExisting ? sameDay.page : page;
    // 설정에서 그림을 껐고 보여 줄 그림이 없으면 빈 그림 자리와 다운로드를 두지 않는다(2026-12-11).
    final showPicture =
        widget.library.todayPictureOn || (shown != null && !shown.noPicture);
    return BookScaffold(
      title: '오늘의 페이지',
      backLabel: widget.onBackToCall == null
          ? StoryPreviewScreen.leaveLabel
          : StoryPreviewScreen.backToCallLabel,
      onBack: _saving ? () {} : _back,
      // 뒤로 가기가 대화로 돌아갈 때도 오프닝으로 바로 나갈 수 있다.
      action: widget.onBackToCall == null
          ? null
          : IconButton(
              tooltip: StoryPreviewScreen.leaveLabel,
              onPressed: _saving ? null : _toOpening,
              icon: const Icon(Icons.home_outlined),
              color: NCColors.cocoaBrown,
            ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          BookScaffold.edge,
          8,
          BookScaffold.edge,
          24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 좁은 화면에서는 날짜가 줄어들어 단추와 겹치지 않는다.
                Flexible(
                  child: Text(
                    koreanDate(_draft.targetDate),
                    overflow: TextOverflow.ellipsis,
                    style: NCBookText.small,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton.icon(
                      onPressed: _saving ? null : _chooseDiaryDate,
                      icon: const Icon(Icons.calendar_month_rounded, size: 18),
                      label: const Text(StoryPreviewScreen.dateLabel),
                    ),
                    // 저장하기 전에도 지금 보이는 그림을 이 기기에 내려받을 수 있다.
                    if (showPicture)
                      PictureDownloadButton(
                        compact: true,
                        record: () => _pageForDownload(shown),
                        photos: sameDay == null
                            ? const {}
                            : widget.library.photosFor(sameDay),
                        showsOriginal: widget.library.journalShowsOriginal,
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_draft.supportNotice case final notice?) ...[
              Container(
                padding: const EdgeInsets.all(12),
                color: NCColors.userPaper,
                child: Text(notice, style: NCBookText.body),
              ),
              const SizedBox(height: 10),
            ],
            // 빈 천이 펼쳐지고, 만들어지면 한 땀씩 수놓인다.
            if (showPicture)
              PictureSpread(
                scene: shown?.shownScene,
                imageId: shown?.shownImageId,
                seed: shown?.seed ?? 0,
                style: shown?.style ?? PictureStyle.yarn,
                animate: keepExisting == false,
                label: page == null
                    ? '비어 있는 천'
                    : keepExisting
                    ? '이 날짜의 기존 그림'
                    : page.noPicture
                    ? '그림 없이 만든 페이지'
                    : '오늘의 실뜨기 그림',
              ),
            // 같은 날짜에 그림이 있으면 이 버튼으로 남길 그림을 고른다.
            if (sameDay != null && freshPicture) ...[
              const SizedBox(height: 6),
              ActionPillRow(
                children: [
                  ActionPill(
                    onPressed: _saving ? null : _choosePicture,
                    icon: const Icon(Icons.collections_outlined),
                    label: Text(
                      '${StoryPreviewScreen.choosePictureLabel} · '
                      '${PictureChoiceSheet.labelOf(_pictureChoice)}',
                    ),
                  ),
                ],
              ),
            ],
            if (sameDay != null && freshPicture)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  StoryPreviewScreen.samePictureHint,
                  textAlign: TextAlign.center,
                  style: NCBookText.small,
                ),
              ),
            const SizedBox(height: 6),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PaperPage(child: _buildPage()),
                    if (_draft.hasStory) ...[
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: _saving ? null : _discard,
                        child: const Text(StoryPreviewScreen.discardLabel),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage() {
    final page = _draft.page;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (page != null)
          ..._buildEditor(page)
        else if (!_draft.hasStory)
          const Text(StoryPreviewScreen.emptyText, style: NCBookText.body)
        else if (_error case final error?) ...[
          Text(error, style: NCBookText.body.copyWith(color: NCColors.danger)),
          const Text('나눈 이야기는 보관해 두었어요.', style: NCBookText.small),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _create,
            child: const Text(StoryPreviewScreen.retryLabel),
          ),
        ] else
          const Text(
            StoryPreviewScreen.loadingText,
            textAlign: TextAlign.center,
            style: NCBookText.body,
          ),
      ],
    );
  }

  List<Widget> _buildEditor(StoryPage page) {
    return [
      // AI 그림에는 털실·자수 화풍이 없다.
      if (!page.noPicture && page.imageId == null)
        Center(
          child: StyleSwitch(value: page.style, onChanged: _setStyle),
        ),
      // 설정에서 그림 만들기를 껐으면 여기서는 새 그림을 만들지 않는다. 다이어리에서 만들 수 있다.
      if (widget.library.todayPictureOn)
        ActionPillRow(
          children: [
            ActionPill(
              onPressed: _drawing || _saving ? null : _redraw,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(
                _drawing
                    ? '그림 만드는 중…'
                    : page.noPicture
                    ? StoryPreviewScreen.makePictureLabel
                    : StoryPreviewScreen.redrawLabel,
              ),
            ),
          ],
        )
      else if (page.noPicture)
        const Text(
          StoryPreviewScreen.noPictureNote,
          textAlign: TextAlign.center,
          style: NCBookText.small,
        ),
      const SizedBox(height: 4),
      TextField(
        controller: _title,
        onChanged: (_) => _keepEdits(),
        maxLength: maxTitleLength,
        style: NCBookText.title,
        decoration: const InputDecoration(labelText: '제목', counterText: ''),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _body,
        onChanged: (_) => _keepEdits(),
        maxLength: maxBodyLength,
        minLines: 4,
        maxLines: null,
        style: NCBookText.body,
        decoration: const InputDecoration(labelText: '본문'),
      ),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: _saving || _drawing ? null : _save,
        icon: const Icon(Icons.menu_book_outlined, size: 18),
        label: const Text(StoryPreviewScreen.saveLabel),
      ),
      const SizedBox(height: 8),
      _keepStatus(),
      const SizedBox(height: 10),
      if (page.isMock) ...[
        Text(
          StoryPreviewScreen.mockNote,
          style: NCBookText.small.copyWith(color: NCColors.warning),
        ),
        const SizedBox(height: 4),
      ],
      const Text(StoryPreviewScreen.keptNote, style: NCBookText.small),
      if (_keepState == _KeepState.kept && widget.library.persistent)
        const Text(StoryPreviewScreen.resumeNote, style: NCBookText.small),
    ];
  }

  /// 임시 보관 상태. 다이어리 저장과 헷갈리지 않게 다른 모양(점선 테두리 없는 작은 띠)으로 둔다.
  Widget _keepStatus() {
    final (text, icon, color) = switch (_keepState) {
      _KeepState.kept => (
        widget.library.persistent
            ? StoryPreviewScreen.keptStatus
            : StoryPreviewScreen.keptMemoryStatus,
        Icons.inventory_2_outlined,
        NCColors.mutedInk,
      ),
      _KeepState.keeping => (
        StoryPreviewScreen.keepingStatus,
        Icons.hourglass_empty_rounded,
        NCColors.mutedInk,
      ),
      _KeepState.failed => (
        StoryPreviewScreen.keepFailedStatus,
        Icons.error_outline_rounded,
        NCColors.danger,
      ),
      _KeepState.unknown => (
        StoryPreviewScreen.notKeptStatus,
        Icons.info_outline_rounded,
        NCColors.mutedInk,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Row(
        key: const ValueKey('keep-status'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: NCBookText.small.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// 오늘의 페이지 초안의 임시 보관 상태.
enum _KeepState { unknown, keeping, kept, failed }
