import 'package:material_ui/material_ui.dart';

import '../../models/look.dart';
import '../../models/volume.dart';
import '../../services/library.dart';
import '../../services/sound_service.dart';
import '../../widgets/paper_page.dart';
import '../garden/gate_screen.dart' show pickFirstVolumeStart;

/// 다이어리 안의 설정: 다이어리의 이름과, 다이어리에 보여 줄 글.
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
  static const nameTitle = '다이어리 이름';
  static const lookTitle = '모양 바꾸기';
  static const lookNote = '고르면 바로 바뀌고 이 브라우저에 저장돼요. 기록은 그대로예요.';
  static const coverLabel = '다이어리 커버';
  static const skyLabel = '대화창 배경';
  static const companionLabel = '캐릭터';
  static const originalLabel = '내 원문만';
  static const aiLabel = 'AI 정리글 (음성 메모 시 편해요)';
  static const savedNotice = '설정을 저장했어요.';
  static const soundLabel = '효과음';
  static const soundNote = '대문이 열릴 때와 페이지를 만들 때 나는 소리예요. 바로 적용되고 이 브라우저에 저장돼요.';
  static const maxLabelLength = 12;
  static const volumeCardTitle = '다이어리 시작일과 완성 기준';
  static const startDateLabel = '다이어리 시작일';
  static const pickStartLabel = '시작일 정하기';
  static const changeStartLabel = '시작일 바꾸기';
  static const currentPeriodLabel = '지금 권 완성 기준';
  static const currentPeriodNote = '바꾸면 지금 권의 완성일이 바로 다시 계산돼요. 기록은 그대로예요.';
  static const periodLabel = '다음 권 완성 기준';
  static const periodNote = '다음 권을 시작할 때 쓰는 기준이에요.';
  static const noVolumeNote =
      '시작일을 정하면 첫 권(30일 기준)이 시작돼요. 시작한 뒤에도 여기서 시작일과 기준을 바꿀 수 있어요.';

  static String day(DateTime at) => '${at.year}년 ${at.month}월 ${at.day}일';

  /// 완성되는 날의 전날(이 권의 마지막 날).
  static DateTime lastDay(DiaryVolume volume) =>
      DateTime(volume.end.year, volume.end.month, volume.end.day - 1);

  /// 지금 권이 끝나는 날 바로 다음 권을 시작한다고 할 때의 예상 완성일.
  static String nextVolumeHint(DiaryVolume volume, VolumePeriod next) =>
      '${volume.number + 1}권을 ${day(volume.end)}에 시작하면 '
      '${day(next.endFrom(volume.end))}에 완성돼요.';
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
  late final _name = TextEditingController(text: widget.library.diaryLabel);
  late bool _original = widget.library.journalShowsOriginal;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _restore() {
    setState(() {
      _name.text = Library.defaultDiaryLabel;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await widget.library.saveSettings(
      diaryLabel: _name.text,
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

  /// 다이어리 시작일과 한 권 완성 기준을 한 카드에서 보여 준다.
  /// 기준은 고르면 바로 저장되고 다음 권부터 쓰인다.
  /// 지금 권의 시작일을 다시 고른다. 오늘 뒤나 보관한 앞 권이 끝나기 전 날짜는 고를 수 없다.
  Future<void> _changeStart(DiaryVolume volume) async {
    final library = widget.library;
    final today = dateOnly(library.now());
    final earliest = library.earliestVolumeStart ?? DateTime(1900);
    final initial = volume.start.isAfter(today) ? today : volume.start;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(earliest) ? earliest : initial,
      firstDate: earliest,
      lastDate: today,
      helpText: DiarySettingsScreen.changeStartLabel,
    );
    if (picked == null || !mounted) return;
    final ok = await library.setVolumeStart(picked);
    if (!mounted) return;
    showNotice(context, ok ? '시작일을 바꿨어요.' : '시작일을 저장하지 못했어요.');
  }

  Widget _volumeCard() {
    final library = widget.library;
    final volume = library.volume;
    final finished = library.finishedVolumes;
    final next = library.nextPeriod;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 96, child: Text(label, style: NCBookText.small)),
          Expanded(child: Text(value, style: NCBookText.body)),
        ],
      ),
    );
    return PaperPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            DiarySettingsScreen.volumeCardTitle,
            style: NCBookText.title,
          ),
          const SizedBox(height: 8),
          if (volume == null) ...[
            row(DiarySettingsScreen.startDateLabel, '아직 정하지 않았어요'),
            const SizedBox(height: 4),
            const Text(
              DiarySettingsScreen.noVolumeNote,
              style: NCBookText.small,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => pickFirstVolumeStart(context, library),
                icon: const Icon(Icons.event_outlined, size: 18),
                label: const Text(DiarySettingsScreen.pickStartLabel),
              ),
            ),
          ] else ...[
            row(
              DiarySettingsScreen.startDateLabel,
              '${DiarySettingsScreen.day(volume.start)} (${volume.number}권)',
            ),
            row('지금 권 기준', volume.period.label),
            row(
              '예상 완성일',
              '${DiarySettingsScreen.day(volume.end)} '
                  '(${DiarySettingsScreen.day(DiarySettingsScreen.lastDay(volume))}까지 기록)',
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _changeStart(volume),
                icon: const Icon(Icons.event_outlined, size: 18),
                label: const Text(DiarySettingsScreen.changeStartLabel),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              DiarySettingsScreen.currentPeriodLabel,
              style: NCBookText.body,
            ),
            const SizedBox(height: 2),
            const Text(
              DiarySettingsScreen.currentPeriodNote,
              style: NCBookText.small,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final period in VolumePeriod.values)
                  ChoiceChip(
                    key: ValueKey('current-${period.key}'),
                    label: Text(period.label),
                    selected: volume.period == period,
                    onSelected: (_) async {
                      final ok = await library.setVolumePeriod(period);
                      if (!ok && mounted) {
                        showNotice(context, '기준을 저장하지 못했어요.');
                      }
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          const Text(DiarySettingsScreen.periodLabel, style: NCBookText.body),
          const SizedBox(height: 2),
          const Text(DiarySettingsScreen.periodNote, style: NCBookText.small),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final period in VolumePeriod.values)
                ChoiceChip(
                  key: ValueKey('next-${period.key}'),
                  label: Text(period.label),
                  selected: next == period,
                  onSelected: (_) async {
                    final ok = await library.setNextPeriod(period);
                    if (!ok && mounted) {
                      showNotice(context, '기준을 저장하지 못했어요.');
                    }
                  },
                ),
            ],
          ),
          if (volume != null) ...[
            const SizedBox(height: 6),
            Text(
              DiarySettingsScreen.nextVolumeHint(volume, next),
              style: NCBookText.small,
            ),
          ],
          if (finished.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('보관한 다이어리', style: NCBookText.body),
            for (final done in finished.reversed)
              Text(
                '${done.number}권 · ${DiarySettingsScreen.day(done.start)} ~ '
                '${DiarySettingsScreen.day(DiarySettingsScreen.lastDay(done))}'
                ' · 기록한 날 ${library.decoratedDates(done).length}일',
                style: NCBookText.small,
              ),
          ],
        ],
      ),
    );
  }

  /// 다이어리 커버, 대화창 배경, 캐릭터. 고르면 바로 이 브라우저에 저장된다.
  Widget _lookCard() {
    final library = widget.library;
    Widget group<T>(
      String title,
      List<T> values,
      T selected,
      String Function(T) label,
      Future<bool> Function(T) pick,
    ) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: NCBookText.body),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final value in values)
                ChoiceChip(
                  label: Text(label(value)),
                  selected: value == selected,
                  onSelected: (_) async {
                    final ok = await pick(value);
                    if (!ok && mounted) {
                      showNotice(context, '고른 모양을 저장하지 못했어요.');
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
    return PaperPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(DiarySettingsScreen.lookTitle, style: NCBookText.title),
          const SizedBox(height: 4),
          const Text(DiarySettingsScreen.lookNote, style: NCBookText.small),
          group<BookKind>(
            DiarySettingsScreen.coverLabel,
            BookKind.values,
            library.diaryCover,
            (v) => v.title,
            (v) => library.setLook(cover: v),
          ),
          group<ChatSky>(
            DiarySettingsScreen.skyLabel,
            ChatSky.values,
            library.chatSky,
            (v) => v.label,
            (v) => library.setLook(sky: v),
          ),
          group<Companion>(
            DiarySettingsScreen.companionLabel,
            Companion.values,
            library.companion,
            (v) => v.label,
            (v) => library.setLook(companion: v),
          ),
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
                  const Text(
                    DiarySettingsScreen.nameTitle,
                    style: NCBookText.title,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '날짜마다 글과 그림이 한 쪽에 담기는 다이어리의 이름을 바꿀 수 있어요.',
                    style: NCBookText.small,
                  ),
                  const SizedBox(height: 8),
                  _nameField(_name, DiarySettingsScreen.nameTitle),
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
                  const Text('다이어리에 보여 줄 글', style: NCBookText.title),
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
                              '대화에서 직접 쓰거나 말한 그대로, 고친 글까지',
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
              builder: (context, _) => _volumeCard(),
            ),
            const SizedBox(height: 18),
            ListenableBuilder(
              listenable: widget.library,
              builder: (context, _) => _lookCard(),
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
