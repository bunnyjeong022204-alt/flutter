import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../widgets/open_book.dart';
import '../../widgets/paper_page.dart';
import '../../widgets/stud_line.dart';

/// 통화가 끝난 뒤: 글과 그림을 만들어 보여주고, 고쳐서 저장한다.
class StoryPreviewScreen extends StatefulWidget {
  const StoryPreviewScreen({
    super.key,
    required this.aiService,
    required this.library,
    required this.draft,
    required this.onLeave,
    required this.onSaved,
    this.clock = DateTime.now,
  });

  static const loadingText = '오늘의 페이지를 만들고 있어요.';
  static const emptyText = '남긴 이야기가 없어 페이지를 만들지 않았어요.';
  static const doneText = '오늘도 수놓았어요';
  static const mockNote = '임시 페이지예요. 실제 AI가 아니라, 말한 문장을 그대로 잇고 낱말로 그림을 골랐어요.';
  static const keptNote = '저장하기 전까지는 책에 들어가지 않아요. 나가면 “내 책”에서 이어서 만들 수 있어요.';
  static const saveLabel = '저장하기';
  static const redrawLabel = '그림 다시 만들기';
  static const discardLabel = '저장하지 않고 버리기';
  static const retryLabel = '다시 시도';
  static const leaveLabel = '전화기 화면으로';
  static const saveFailed = '저장하지 못했어요. 이 화면을 닫지 말고 다시 시도해 주세요.';

  final AiService aiService;
  final Library library;
  final CallDraft draft;
  final VoidCallback onLeave;
  final VoidCallback onSaved;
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
  bool _stitched = false;

  @override
  void initState() {
    super.initState();
    final page = _draft.page;
    if (page != null) {
      _fill(page);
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
      final page = StoryPage(
        title: made.title,
        body: made.body,
        scene: made.scene,
        seed: 0,
        isMock: made.isMock,
      );
      final draft = _draft.withPage(page, supportNotice: made.supportNotice);
      // 화면을 이미 나갔어도 만든 페이지는 보관해 다시 만들지 않는다.
      final stillKept = widget.library.drafts.any(
        (d) => d.sessionId == draft.sessionId,
      );
      if (mounted || stillKept) await widget.library.saveDraft(draft);
      if (!mounted) return;
      setState(() {
        _draft = draft;
        _fill(page);
      });
    } on AiException catch (e) {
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
    widget.library.saveDraft(_draft);
  }

  Future<void> _redraw() async {
    final page = _draft.page!;
    setState(() => _drawing = true);
    try {
      final made = await widget.aiService.createScene(
        _draft.sessionId,
        _title.text,
        _body.text,
      );
      if (!mounted) return;
      final seed = _draft.page!.seed + 1;
      setState(() {
        _stitched = false;
        _draft = _draft.withPage(
          _draft.page!.copyWith(
            scene: made.scene,
            seed: seed,
            isMock: page.isMock || made.isMock,
          ),
        );
      });
      await widget.library.saveDraft(_draft);
    } on AiException catch (e) {
      if (mounted) showNotice(context, e.message);
    } finally {
      if (mounted) setState(() => _drawing = false);
    }
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final body = _body.text.trim();
    if (title.isEmpty || body.isEmpty) {
      showNotice(context, '제목과 본문을 모두 적어 주세요.');
      return;
    }
    final existing = widget.library.recordOn(_draft.startedAt);
    if (existing != null) {
      final replace = await confirmAction(
        context,
        message: '이 날짜의 페이지가 이미 있어요. 「${existing.page.title}」를 새 이야기로 바꿀까요?',
        action: '바꾸기',
      );
      if (!replace || !mounted) return;
    }
    setState(() => _saving = true);
    final saved = await widget.library.save(
      DailyRecord(
        id: existing?.id ?? 'record_${_draft.sessionId}',
        date: DateUtils.dateOnly(_draft.startedAt),
        page: _draft.page!.copyWith(title: title, body: body),
        conversation: _draft.messages,
        updatedAt: widget.clock(),
      ),
    );
    if (saved) await widget.library.removeDraft(_draft.sessionId);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      widget.onSaved();
    } else {
      showNotice(context, StoryPreviewScreen.saveFailed);
    }
  }

  Future<void> _discard() async {
    final ok = await confirmAction(
      context,
      message: '이 통화와 만든 페이지를 지울까요? 되돌릴 수 없어요.',
      action: '버리기',
    );
    if (!ok) return;
    await widget.library.removeDraft(_draft.sessionId);
    if (mounted) widget.onLeave();
  }

  @override
  Widget build(BuildContext context) {
    final page = _draft.page;
    return WideFrame(
      child: BookScaffold(
        title: '오늘의 페이지',
        backLabel: StoryPreviewScreen.leaveLabel,
        onBack: widget.onLeave,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(koreanDate(_draft.startedAt), style: NCBookText.small),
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
              PictureSpread(
                scene: page?.scene,
                seed: page?.seed ?? 0,
                animate: true,
                label: page == null ? '비어 있는 천' : '오늘의 실뜨기 그림',
                onCompleted: () => setState(() => _stitched = true),
              ),
              const SizedBox(height: 14),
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
          Text(
            error,
            style: NCBookText.body.copyWith(color: NCColors.cherryBurgundy),
          ),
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
      // 수를 다 놓으면 나타난다. 자리는 미리 잡아 화면이 밀리지 않게 한다.
      AnimatedOpacity(
        opacity: _stitched ? 1 : 0,
        duration: const Duration(milliseconds: 350),
        child: const Column(
          children: [
            StudLine(),
            SizedBox(height: 6),
            Text(StoryPreviewScreen.doneText, style: NCBookText.small),
          ],
        ),
      ),
      Center(
        child: TextButton.icon(
          onPressed: _drawing || _saving ? null : _redraw,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(_drawing ? '다시 수놓는 중…' : StoryPreviewScreen.redrawLabel),
        ),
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
      FilledButton(
        onPressed: _saving || _drawing ? null : _save,
        child: const Text(StoryPreviewScreen.saveLabel),
      ),
      const SizedBox(height: 10),
      if (page.isMock) ...[
        Text(
          StoryPreviewScreen.mockNote,
          style: NCBookText.small.copyWith(color: NCColors.cherryBurgundy),
        ),
        const SizedBox(height: 4),
      ],
      const Text(StoryPreviewScreen.keptNote, style: NCBookText.small),
    ];
  }
}
