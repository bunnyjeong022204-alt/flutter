import 'package:material_ui/material_ui.dart';

import '../../models/story.dart';
import '../../services/library.dart';
import '../../widgets/paper_page.dart';
import '../../services/analytics.dart';

/// 저장한 페이지의 제목과 본문 고치기. 다이어리에 보이는 글 전체를 한 입력 칸에서 바로
/// 고친다(2026-12-04 사용자 요청: 따로 덧붙이는 칸을 두지 않는다). 다이어리가 내 원문을 보여 주는
/// 설정이면 원문을, 아니면 정리글을 고친다. 대화 자체는 그대로 남는다. 취소하면 저장된 글이 그대로다.
class EditPageScreen extends StatefulWidget {
  const EditPageScreen({
    super.key,
    required this.library,
    required this.record,
  });

  static const saveLabel = '수정 저장';
  static const cancelLabel = '취소';
  static const bodyLabel = '본문';

  final Library library;
  final DailyRecord record;

  @override
  State<EditPageScreen> createState() => _EditPageScreenState();
}

class _EditPageScreenState extends State<EditPageScreen> {
  /// 다이어리가 내 원문을 보여 주는지. 그렇다면 원문을 고친다.
  late final bool _original = widget.library.journalShowsOriginal;
  late final String _initialBody = _original
      ? widget.record.originalText
      : widget.record.page.body;
  late final _title = TextEditingController(text: widget.record.page.title);
  late final _body = TextEditingController(text: _initialBody);
  bool _saving = false;

  bool get _changed =>
      _title.text.trim() != widget.record.page.title ||
      _body.text.trim() != _initialBody.trim();

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // 사용자가 쓴 제목은 그대로 둔다. 비워 두었을 때만 기본 제목을 쓴다.
    final title = _title.text.trim().isEmpty
        ? defaultTitle
        : _title.text.trim();
    final body = _body.text.trim();
    if (body.isEmpty) {
      showNotice(context, '본문을 적어 주세요.');
      return;
    }
    if (!_original && body.length > maxBodyLength) {
      showNotice(context, '본문이 너무 길어요. 조금 줄여 주세요.');
      return;
    }
    setState(() => _saving = true);
    final record = widget.library.recordById(widget.record.id) ?? widget.record;
    final saved = await widget.library.save(
      _original
          // 고친 원문 전체를 저장한다. 예전에 덧붙인 글도 이 안에 들어 있으니 따로 두지 않는다.
          ? record.copyWith(
              page: record.page.copyWith(title: title),
              originalEdit: body,
              additions: const [],
              updatedAt: DateTime.now(),
            )
          : record.copyWith(
              page: record.page.copyWith(title: title, body: body),
              updatedAt: DateTime.now(),
            ),
    );
    if (!mounted) return;
    if (saved) {
      Analytics.pageEdited('text');
      Navigator.pop(context, true);
    } else {
      setState(() => _saving = false);
      showNotice(context, '저장하지 못했어요. 다시 시도해 주세요.');
    }
  }

  Future<void> _cancel() async {
    if (_changed) {
      final leave = await confirmAction(
        context,
        message: '고친 내용을 버릴까요? 저장해 둔 글은 그대로예요.',
        action: '버리기',
        danger: true,
      );
      if (!leave || !mounted) return;
    }
    Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    return BookScaffold(
      title: '글 수정',
      backLabel: EditPageScreen.cancelLabel,
      onBack: _cancel,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          BookScaffold.edge,
          8,
          BookScaffold.edge,
          24,
        ),
        child: PaperPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(koreanDate(widget.record.date), style: NCBookText.small),
              const SizedBox(height: 10),
              TextField(
                controller: _title,
                maxLength: maxTitleLength,
                style: NCBookText.title,
                decoration: const InputDecoration(
                  labelText: '제목',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _body,
                maxLength: _original ? null : maxBodyLength,
                minLines: 10,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                style: NCBookText.body,
                decoration: const InputDecoration(
                  labelText: EditPageScreen.bodyLabel,
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? '저장 중…' : EditPageScreen.saveLabel),
              ),
              TextButton(
                onPressed: _saving ? null : _cancel,
                child: const Text(EditPageScreen.cancelLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
