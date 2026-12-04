import 'package:material_ui/material_ui.dart';

import '../../models/volume.dart';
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
  static const periodLabel = '한 권 완성 기준';
  static const periodNote = '고른 기준은 다음 권부터 적용돼요. 지금 권의 시작일과 완성일은 바뀌지 않아요.';
  static const noVolumeNote =
      '정원문에서 다이어리 시작일을 정하면 첫 권(30일)이 시작돼요. 고른 기준은 2권부터 적용돼요.';

  static String day(DateTime at) => '${at.year}년 ${at.month}월 ${at.day}일';

  static String volumeSummary(DiaryVolume volume) =>
      '지금 다이어리: ${volume.number}권 · ${volume.period.label} 기준\n'
      '${day(volume.start)} 시작 · ${day(volume.end)} 완성';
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
      '대화 글은 이 컴퓨터에서 도는 앱 서버로 보내요. 답장은 이 컴퓨터의 무료 로컬 AI(Ollama)가 '
      '만들고, 이때 지금 이야기와 관련 있는 지난 기록 몇 개를 함께 읽어요. 페이지는 무료 규칙으로 '
      '만들어요. 외부 AI로는 보내지 않아요. '
      '음성 입력은 브라우저 받아쓰기의 기기 내 모드로만 듣고, 이 모드가 없는 브라우저에서는 '
      '마이크를 꺼요. 답을 읽어 주는 목소리는 이 브라우저 안에서 Supertonic으로 만들어요.';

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

  /// 한 권 완성 기준. 고르면 바로 저장되고 다음 권부터 쓰인다.
  Widget _periodPage() {
    final library = widget.library;
    final volume = library.volume;
    final finished = library.finishedVolumes;
    return PaperPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(DiarySettingsScreen.periodLabel, style: NCBookText.title),
          const SizedBox(height: 4),
          Text(
            volume == null
                ? DiarySettingsScreen.noVolumeNote
                : '${DiarySettingsScreen.volumeSummary(volume)}\n'
                      '${DiarySettingsScreen.periodNote}',
            style: NCBookText.small,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final period in VolumePeriod.values)
                ChoiceChip(
                  label: Text(period.label),
                  selected: library.nextPeriod == period,
                  onSelected: (_) async {
                    final ok = await library.setNextPeriod(period);
                    if (!ok && mounted) {
                      showNotice(context, '기준을 저장하지 못했어요.');
                    }
                  },
                ),
            ],
          ),
          if (finished.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('보관한 다이어리', style: NCBookText.body),
            for (final done in finished.reversed)
              Text(
                '${done.number}권 · ${DiarySettingsScreen.day(done.start)} ~ '
                '${DiarySettingsScreen.day(DateTime(done.end.year, done.end.month, done.end.day - 1))}'
                ' · 기록한 날 ${library.decoratedDates(done).length}일',
                style: NCBookText.small,
              ),
          ],
        ],
      ),
    );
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
            // 고르면 바로 저장되는 항목이라 '설정 저장' 단추 아래에 둔다.
            ListenableBuilder(
              listenable: widget.library,
              builder: (context, _) => _periodPage(),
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
