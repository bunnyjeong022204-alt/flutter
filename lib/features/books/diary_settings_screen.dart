import 'package:material_ui/material_ui.dart';

import '../../services/library.dart';
import '../../services/sound_service.dart';
import '../../widgets/paper_page.dart';

/// 다이어리 안의 설정: 일지·그림의 표시 이름과, 일지에 보여 줄 글.
/// 보기 설정만 바꾸고 기록의 글(원문·AI 정리글)은 건드리지 않는다.
class DiarySettingsScreen extends StatefulWidget {
  const DiarySettingsScreen({
    super.key,
    required this.library,
    this.sound,
    this.backLabel = '다이어리로',
  });

  static const title = '설정';
  static const saveLabel = '설정 저장';
  static const restoreLabel = '기본 이름으로';
  static const originalLabel = '내 원문만';
  static const aiLabel = 'AI 정리글 (음성 메모 시 편해요)';
  static const savedNotice = '설정을 저장했어요.';
  static const soundLabel = '효과음';
  static const soundNote = '대문이 열릴 때와 페이지를 만들 때 나는 소리예요. 바로 적용되고 이 브라우저에 저장돼요.';
  static const maxLabelLength = 12;
  static const deleteAllLabel = '모든 기록 삭제';
  static const deleteAllAction = '모두 삭제';
  static const deleteAllQuestion =
      '저장한 기록(글·그림·대화·사진)과 만들다 만 페이지를 모두 지울까요? 되돌릴 수 없어요.';

  /// 실제 저장·전송 방식과 맞춘 안내. 사진은 어디로도 보내지 않는다.
  static const storageNote =
      '글·그림·대화·사진은 이 브라우저에만 저장돼요. 암호화하지 않으며, '
      '브라우저의 사이트 데이터를 지우면 함께 사라질 수 있어요.';
  static const sendingNote =
      '사진은 밖으로 보내지 않아요(그림 참고 사진도 이 기기에서만 읽어요). '
      '대화 글은 답장과 페이지를 만들 때 이 앱의 서버로 보내요. 서버는 무료 임시 응답만 쓰고 '
      '외부 AI로는 보내지 않아요. '
      '음성 입력을 쓰면 Chrome이 목소리를 Google로 보내 글로 바꿔요.';

  final Library library;

  /// 효과음 스위치가 바꿀 소리. 없으면 스위치를 보이지 않는다.
  final SoundController? sound;
  final String backLabel;

  static Route<void> route(
    Library library, {
    SoundController? sound,
    String backLabel = '다이어리로',
  }) => MaterialPageRoute(
    builder: (_) => DiarySettingsScreen(
      library: library,
      sound: sound,
      backLabel: backLabel,
    ),
  );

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

  Future<void> _deleteAll() async {
    final ok = await confirmAction(
      context,
      message: DiarySettingsScreen.deleteAllQuestion,
      action: DiarySettingsScreen.deleteAllAction,
      danger: true,
    );
    if (!ok) return;
    final deleted = await widget.library.deleteEverything();
    if (mounted) showNotice(context, deleted ? '모두 지웠어요.' : '지우지 못했어요.');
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
      backLabel: widget.backLabel,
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
            if (widget.sound case final sound?) ...[
              PaperPage(
                child: ListenableBuilder(
                  listenable: sound,
                  // 종이 위에서 스위치 물결이 보이도록 투명한 Material 을 깐다.
                  builder: (context, _) => Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        DiarySettingsScreen.soundLabel,
                        style: NCBookText.title,
                      ),
                      subtitle: const Text(
                        DiarySettingsScreen.soundNote,
                        style: NCBookText.small,
                      ),
                      value: sound.enabled,
                      onChanged: (on) {
                        sound.setEnabled(on);
                        widget.library.setSoundEnabled(on);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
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
            const SizedBox(height: 18),
            PaperPage(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('저장과 삭제', style: NCBookText.title),
                  const SizedBox(height: 6),
                  const Text(
                    DiarySettingsScreen.storageNote,
                    style: NCBookText.body,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    DiarySettingsScreen.sendingNote,
                    style: NCBookText.small,
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _deleteAll,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text(DiarySettingsScreen.deleteAllLabel),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
