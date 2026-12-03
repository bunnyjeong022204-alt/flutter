import 'package:material_ui/material_ui.dart';

import '../../models/story.dart';
import '../../services/library.dart';
import '../../widgets/paper_page.dart';

/// 저장한 페이지의 제목과 본문 고치기. 취소하면 저장된 글이 그대로 남는다.
class EditPageScreen extends StatefulWidget {
  const EditPageScreen({
    super.key,
    required this.library,
    required this.record,
  });

  static const saveLabel = '수정 저장';
  static const cancelLabel = '취소';

  final Library library;
  final DailyRecord record;

  @override
  State<EditPageScreen> createState() => _EditPageScreenState();
}

class _EditPageScreenState extends State<EditPageScreen> {
  late final _title = TextEditingController(text: widget.record.page.title);
  late final _body = TextEditingController(text: widget.record.page.body);
  final _addition = TextEditingController();
  bool _saving = false;

  bool get _changed =>
      _title.text.trim() != widget.record.page.title ||
      _body.text.trim() != widget.record.page.body ||
      _addition.text.trim().isNotEmpty;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _addition.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // 사용자가 쓴 제목은 그대로 둔다. 비워 두었을 때만 기본 제목을 쓴다.
    final title = _title.text.trim().isEmpty
        ? defaultTitle
        : _title.text.trim();
    final body = _body.text.trim();
    final addition = _addition.text.trim();
    if (body.isEmpty) {
      showNotice(context, '본문을 적어 주세요.');
      return;
    }
    final updatedBody = addition.isEmpty ? body : '$body\n\n$addition';
    if (updatedBody.length > maxBodyLength) {
      showNotice(context, '본문이 너무 길어요. 덧붙이는 내용을 줄여 주세요.');
      return;
    }
    setState(() => _saving = true);
    final record = widget.library.recordById(widget.record.id) ?? widget.record;
    final saved = await widget.library.save(
      record.copyWith(
        page: record.page.copyWith(title: title, body: updatedBody),
        updatedAt: DateTime.now(),
        // 덧붙인 글은 사용자가 직접 쓴 원문이라 따로도 남긴다(일지의 '내 원문만' 보기).
        additions: addition.isEmpty
            ? record.additions
            : [...record.additions, addition],
      ),
    );
    if (!mounted) return;
    if (saved) {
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
                maxLength: maxBodyLength,
                minLines: 8,
                maxLines: null,
                style: NCBookText.body,
                decoration: const InputDecoration(labelText: '본문'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _addition,
                maxLength: maxBodyLength,
                minLines: 3,
                maxLines: null,
                style: NCBookText.body,
                decoration: const InputDecoration(
                  labelText: '기록에 덧붙일 내용',
                  hintText: '기존 기록 뒤에 이어 쓸 내용을 적어 주세요.',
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
