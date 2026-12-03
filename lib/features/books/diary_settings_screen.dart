import 'package:material_ui/material_ui.dart';

import '../../services/library.dart';
import '../../widgets/paper_page.dart';

/// 다이어리 안의 설정: 일지·그림의 표시 이름과, 일지에 보여 줄 글.
/// 보기 설정만 바꾸고 기록의 글(원문·AI 정리글)은 건드리지 않는다.
class DiarySettingsScreen extends StatefulWidget {
  const DiarySettingsScreen({super.key, required this.library});

  static const title = '설정';
  static const saveLabel = '설정 저장';
  static const restoreLabel = '기본 이름으로';
  static const originalLabel = '내 원문만';
  static const aiLabel = 'AI 정리글 (음성 메모 시 편해요)';
  static const savedNotice = '설정을 저장했어요.';
  static const maxLabelLength = 12;

  final Library library;

  static Route<void> route(Library library) =>
      MaterialPageRoute(builder: (_) => DiarySettingsScreen(library: library));

  @override
  State<DiarySettingsScreen> createState() => _DiarySettingsScreenState();
}

class _DiarySettingsScreenState extends State<DiarySettingsScreen> {
  late final _journal = TextEditingController(
    text: widget.library.journalLabel,
  );
  late final _picture = TextEditingController(
    text: widget.library.pictureLabel,
  );
  late bool _original = widget.library.journalShowsOriginal;
  bool _saving = false;

  @override
  void dispose() {
    _journal.dispose();
    _picture.dispose();
    super.dispose();
  }

  void _restore() {
    setState(() {
      _journal.text = Library.defaultJournalLabel;
      _picture.text = Library.defaultPictureLabel;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await widget.library.saveSettings(
      journalLabel: _journal.text,
      pictureLabel: _picture.text,
      journalShowsOriginal: _original,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    showNotice(
      context,
      ok ? DiarySettingsScreen.savedNotice : '설정을 저장하지 못했어요.',
    );
    if (ok) Navigator.pop(context);
  }

  Widget _nameField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      maxLength: DiarySettingsScreen.maxLabelLength,
      style: NCBookText.body,
      decoration: InputDecoration(labelText: label, hintText: '비워 두면 기본 이름이에요'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BookScaffold(
      title: DiarySettingsScreen.title,
      backLabel: '다이어리로',
      onBack: () => Navigator.pop(context),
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
            PaperPage(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('보기 이름', style: NCBookText.title),
                  const SizedBox(height: 4),
                  const Text(
                    '다이어리 안의 두 보기 이름을 원하는 대로 바꿀 수 있어요.',
                    style: NCBookText.small,
                  ),
                  const SizedBox(height: 8),
                  _nameField(_journal, '일지 이름'),
                  _nameField(_picture, '그림 이름'),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _restore,
                      child: const Text(DiarySettingsScreen.restoreLabel),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PaperPage(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('일지에 보여 줄 글', style: NCBookText.title),
                  const SizedBox(height: 4),
                  const Text(
                    '두 글은 모두 그대로 보관돼요. 보기만 바뀌어요.',
                    style: NCBookText.small,
                  ),
                  RadioGroup<bool>(
                    groupValue: _original,
                    onChanged: (value) =>
                        setState(() => _original = value ?? true),
                    // 종이 위에서도 눌림 물결이 보이도록 투명한 Material 을 깐다.
                    child: const Material(
                      type: MaterialType.transparency,
                      child: Column(
                        children: [
                          RadioListTile<bool>(
                            value: true,
                            title: Text(
                              DiarySettingsScreen.originalLabel,
                              style: NCBookText.body,
                            ),
                            subtitle: Text(
                              '대화에서 직접 쓰거나 말한 그대로, 덧붙인 글까지',
                              style: NCBookText.small,
                            ),
                          ),
                          RadioListTile<bool>(
                            value: false,
                            title: Text(
                              DiarySettingsScreen.aiLabel,
                              style: NCBookText.body,
                            ),
                            subtitle: Text(
                              '오늘의 페이지에서 저장한 제목과 본문',
                              style: NCBookText.small,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? '저장 중…' : DiarySettingsScreen.saveLabel),
            ),
          ],
        ),
      ),
    );
  }
}
