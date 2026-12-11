import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/volume.dart';
import '../../services/library.dart';
import '../../services/sound_service.dart';
import '../../widgets/paper_page.dart';
import '../../services/analytics.dart';
import 'look_editor.dart';

export 'look_editor.dart' show LookPhotoPicker, lookPhotoPicker, pickLookPhoto;

/// 첫 권의 시작일을 사용자에게 묻는다(오늘 이후는 고를 수 없다). 설정의 챕터 카드가 쓴다.
/// 고르지 않으면 아무것도 정하지 않는다. [diaryId] 를 주지 않으면 오프닝 다이어리의 챕터다.
Future<void> pickFirstVolumeStart(
  BuildContext context,
  Library library, {
  String? diaryId,
}) async {
  final chapter = library.chapterOf(diaryId ?? library.gateDiaryId);
  final today = dateOnly(library.now());
  final records = library.recordsIn(chapter.diaryId);
  final earliest = records.isEmpty ? today : dateOnly(records.first.date);
  final picked = await showDatePicker(
    context: context,
    initialDate: earliest.isAfter(today) ? today : earliest,
    firstDate: DateTime(1900),
    lastDate: today,
    helpText: DiarySettingsScreen.startDateHelp,
  );
  if (picked == null) return;
  await chapter.startFirst(picked);
}

/// 다이어리 안의 설정: 다이어리의 이름과, 다이어리에 보여 줄 글.
/// 보기 설정만 바꾸고 기록의 글(원문·AI 정리글)은 건드리지 않는다.
class DiarySettingsScreen extends StatefulWidget {
  const DiarySettingsScreen({
    super.key,
    required this.library,
    this.sound,
    this.backLabel = '다이어리로',
    this.diaryId,
  });

  static const title = '설정';
  static const saveLabel = '설정 저장';
  static const restoreLabel = '기본 이름으로';
  static const nameTitle = '다이어리 이름';
  static const lookTitle = '모양 바꾸기';
  static const lookNote = '모양을 고르거나 사진을 올리면 바로 바뀌고 이 기기에 저장돼요. 기록은 그대로예요.';
  static const originalLabel = '내 원문만';
  static const aiLabel = 'AI 정리글 (음성 메모 시 편해요)';
  static const savedNotice = '설정을 저장했어요.';
  static const soundLabel = '효과음';
  static const voiceTitle = '음성 입력';

  /// 음성 입력 안내(2026-12-07 사용자 요청).
  static const voiceNote =
      'Chrome 음성 입력을 사용하면 음성이 텍스트로 변환되는 과정에서 Google에 전송될 수 있어요.';
  static const soundNote = '대문이 열릴 때와 페이지를 만들 때 나는 소리예요. 바로 적용되고 이 브라우저에 저장돼요.';
  static const maxLabelLength = 12;
  static const volumeCardTitle = '다이어리 시작일과 완성 기준';

  /// 카드 제목 아래 한 줄(2026-12-10 사용자 요청).
  static const volumeCardInvite = '다이어리를 채워 문을 꾸며보세요';
  static const startDateLabel = '다이어리 시작일';
  static const pickStartLabel = '시작일 정하기';
  static const changeStartLabel = '시작일 바꾸기';
  static const periodLabel = '다음 챕터 완성 기준';
  static const periodNote = '바꾸면 다음 챕터부터 적용돼요. 지금 챕터의 기간은 바뀌지 않아요.';
  static const firstPeriodLabel = '완성 기준';
  static const firstPeriodNote = '첫 챕터를 시작할 때 쓰는 기준이에요. 직접 골라 주세요.';
  static const noVolumeNote =
      '완성 기준을 고른 뒤 시작일을 정하면 첫 챕터가 시작돼요. 시작한 뒤에도 시작일은 여기서 바꿀 수 있어요.';
  static const startDateHelp = '첫 다이어리를 시작한 날';

  /// 챕터 켜기/끄기(2026-12-10 사용자 요청).
  static const chaptersLabel = '챕터 쓰기';
  static const chaptersOffNote =
      '끄면 챕터 시작일과 오프닝 문의 꽃·잎 장식이 적용되지 않아요. 정해 둔 시작일과 보관한 챕터는 지우지 않고, '
      '다시 켜면 그 날짜로 이어져요.';

  /// 오늘의 페이지 그림 만들기(2026-12-10 사용자 요청).
  static const todayPictureTitle = '오늘의 페이지 그림';
  static const todayPictureNote =
      '켜 두면 오늘의 페이지에서 기록 글로 AI 그림을 만들어요. '
      '끄면 오늘의 페이지에서 새 그림을 만들지 않고(그림 요청을 보내지 않아요) 글만 저장해요. 이미 저장한 그림은 숨기거나 지우지 않고, '
      '다이어리에서 그림을 새로 만들거나 버릴 수 있어요. 바로 적용되고 이 브라우저에 저장돼요.';

  static String day(DateTime at) => '${at.year}년 ${at.month}월 ${at.day}일';

  /// 완성되는 날의 전날(이 챕터의 마지막 날).
  static DateTime lastDay(DiaryVolume volume) =>
      DateTime(volume.end.year, volume.end.month, volume.end.day - 1);

  /// 지금 챕터가 끝나는 날 바로 다음 챕터를 시작한다고 할 때의 예상 완성일.
  static String nextVolumeHint(DiaryVolume volume, VolumePeriod next) =>
      '다음 챕터를 ${day(volume.end)}에 시작하면 '
      '${day(next.endFrom(volume.end))}에 완성돼요.';
  // ── 여러 다이어리(2026-12-10 사용자 요청) ──
  static const diaryPickLabel = '설정할 다이어리';
  static const diaryPickNote =
      '이름, 시작일과 완성 기준은 다이어리마다 따로예요. 표지와 보여 줄 글은 모든 다이어리에 같이 적용돼요.';
  static const deleteDiaryLabel = '이 다이어리 삭제';
  static const lastDiaryNote = '다이어리가 하나뿐이라 삭제할 수 없어요.';
  static const gateTitle = '오프닝 정원 장식';
  static const gateNote =
      '고른 다이어리 한 권의 챕터 장식만 오프닝 문에 보여요. 대화창에서 고른 다이어리와는 따로예요.';
  static String gateMissingNote(String name) =>
      '오프닝에 보여 주던 다이어리가 삭제되어 지금은 「$name」의 장식을 보여 줘요. 다른 다이어리를 고를 수 있어요.';
  static String deleteDiaryQuestion(String name, int count) =>
      '「$name」 다이어리를 삭제할까요? 이 다이어리의 기록 $count개(글·그림·대화·사진·꾸밈)와 '
      '이 다이어리에 저장하려던 만들다 만 페이지도 함께 지워지고, 삭제한 뒤에는 되돌릴 수 없어요.';

  static const deleteAllLabel = '모든 기록 삭제';
  static const deleteAllAction = '모두 삭제';
  static const deleteAllQuestion =
      '모든 다이어리에 저장한 기록(글·그림·대화·사진)과 만들다 만 페이지를 모두 지울까요? 다이어리 목록과 다이어리별 설정은 남아요. 되돌릴 수 없어요.';

  static const deleteTitle = '삭제';
  static const photoNote =
      '올린 사진은 밖으로 보내지 않고 이 기기에만 저장해요. 암호화하지 않아요. 모든 기록 삭제로는 지워지지 않고, '
      '‘기본 이미지로’를 누르면 지워져요.';

  /// 실제 저장·전송 방식과 맞춘 안내. 사진은 어디로도 보내지 않는다.
  static const storageNote =
      '저장한 글·그림(AI 그림 포함)·대화·사진과 설정은 이 기기에만 보관돼요. 웹에서는 브라우저의 사이트 데이터를 지우면 함께 사라질 수 있어요. '
      '암호화하지 않아요.';
  static const sendingNote =
      '사진 파일과 녹음 소리는 서버로 보내지 않아요. 대화 글과 선택된 관련 기록 일부는 '
      'Render 앱 서버를 거쳐 Google Gemini 무료 등급으로 전송돼 답변에 사용돼요. '
      'Google은 무료 등급에 입력된 내용을 제품 개선에 사용할 수 있어요. 오늘의 페이지 글과 그림 장면도 '
      '같은 경로로 Gemini 무료 등급이 만들고, 무료 한도에 닿거나 오류가 나면 Render 서버의 무료 규칙으로 만들어요. '
      '무료 한도에 닿으면 AI 답변 요청을 멈추며 결제를 시도하지 않아요. '
      'AI 그림을 만들 때는 그 날짜 기록의 제목·글 앞부분과 장면 낱말이 Render 앱 서버를 거쳐 '
      'Cloudflare Workers AI 무료 플랜으로 전송돼 그림에 사용돼요. 사진·사진 스티커·이 기기의 그림은 보내지 않아요. '
      '그림 무료 한도에 닿으면 그날은 그림 요청을 멈추고 털실 그림으로 보여 드리며 결제를 시도하지 않아요. '
      'Render 무료 서버가 잠들면 다시 깨어나는 첫 요청에 약 1분 걸릴 수 있어요. '
      '음성 입력은 브라우저 안에서 글로 바꿔요. 인식된 글을 보내면 위 대화 경로로 전송돼요. '
      '기기 안 음성 답변을 사용할 수 없는 기기에서는 답을 글로 확인해 주세요.';

  final Library library;

  /// 처음 보여 줄 다이어리. 없으면 대화창에서 마지막으로 고른 다이어리다.
  final String? diaryId;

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
  /// 이름·챕터를 바꾸는 다이어리.
  late String _diaryId = widget.diaryId ?? widget.library.chatDiaryId;

  String get _savedName => widget.library.diaryById(_diaryId)?.name ?? '';

  late final _name = TextEditingController(
    text: Library.labelOf(widget.library.diaryById(_diaryId)!),
  );

  /// 설정할 다이어리를 바꾼다. 고치던 이름은 잃지 않도록 먼저 그 다이어리에 저장한다.
  Future<void> _pickDiary(String id) async {
    if (id == _diaryId) return;
    final typed = _name.text.trim();
    final old = Library.labelOf(widget.library.diaryById(_diaryId)!);
    if (typed != old && typed != _savedName) {
      final ok = await widget.library.renameDiary(_diaryId, typed);
      if (!ok && mounted) showNotice(context, '이름을 저장하지 못했어요.');
    }
    if (!mounted) return;
    setState(() {
      _diaryId = id;
      _name.text = Library.labelOf(widget.library.diaryById(id)!);
    });
  }

  /// 다이어리와 그 안의 기록을 지운다. 확인창에서 취소하면 아무것도 바꾸지 않는다.
  Future<void> _deleteDiary() async {
    final library = widget.library;
    final diary = library.diaryById(_diaryId);
    if (diary == null || library.diaries.length <= 1) return;
    final name = Library.labelOf(diary);
    final ok = await confirmAction(
      context,
      message: DiarySettingsScreen.deleteDiaryQuestion(
        name,
        library.recordsIn(diary.id).length,
      ),
      action: DiarySettingsScreen.deleteDiaryLabel,
      danger: true,
    );
    if (!ok || !mounted) return;
    final wasGate = library.gateDiaryId == diary.id;
    final wasChat = library.chatDiaryId == diary.id;
    final deleted = await library.deleteDiary(diary.id);
    if (!mounted) return;
    if (!deleted) {
      showNotice(context, '다이어리를 삭제하지 못했어요.');
      return;
    }
    final fallback = Library.labelOf(
      library.diaryById(library.defaultDiaryId)!,
    );
    setState(() {
      _diaryId = library.chatDiaryId;
      _name.text = Library.labelOf(library.diaryById(_diaryId)!);
    });
    showNotice(
      context,
      [
        '「$name」 다이어리를 삭제했어요.',
        if (wasGate) '오프닝 정원은 이제 「$fallback」의 장식을 보여 줘요.',
        if (wasChat) '대화창은 이제 「$fallback」에 저장해요.',
      ].join(' '),
    );
  }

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
      diaryId: _diaryId,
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
    if (deleted) Analytics.allDeleted();
    if (mounted) showNotice(context, deleted ? '모두 지웠어요.' : '지우지 못했어요.');
  }

  /// 다이어리 시작일과 한 권 완성 기준을 한 카드에서 보여 준다.
  /// 기준은 고르면 바로 저장되고 다음 권부터 쓰인다.
  /// 지금 권의 시작일을 다시 고른다. 오늘 뒤나 보관한 앞 권이 끝나기 전 날짜는 고를 수 없다.
  Future<void> _changeStart(DiaryVolume volume) async {
    final library = widget.library;
    final chapter = library.chapterOf(_diaryId);
    final today = dateOnly(library.now());
    final earliest = chapter.earliestStart ?? DateTime(1900);
    final initial = volume.start.isAfter(today) ? today : volume.start;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(earliest) ? earliest : initial,
      firstDate: earliest,
      lastDate: today,
      helpText: DiarySettingsScreen.changeStartLabel,
    );
    if (picked == null || !mounted) return;
    final ok = await chapter.setStart(picked);
    if (!mounted) return;
    showNotice(context, ok ? '시작일을 바꿨어요.' : '시작일을 저장하지 못했어요.');
  }

  Widget _volumeCard() {
    final library = widget.library;
    final chapter = library.chapterOf(_diaryId);
    final on = chapter.on;
    final volume = chapter.volume;
    final finished = chapter.finishedVolumes;
    final next = chapter.nextPeriod;
    final chosen = chapter.chosenPeriod;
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
          Text(
            '${DiarySettingsScreen.volumeCardTitle} · '
            '${Library.labelOf(library.diaryById(_diaryId)!)}',
            style: NCBookText.title,
          ),
          const SizedBox(height: 4),
          const Text(
            DiarySettingsScreen.volumeCardInvite,
            style: NCBookText.small,
          ),
          // 종이 위에서 스위치 물결이 보이도록 투명한 Material 을 깐다.
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              key: const ValueKey('chapters-switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                DiarySettingsScreen.chaptersLabel,
                style: NCBookText.body,
              ),
              subtitle: const Text(
                DiarySettingsScreen.chaptersOffNote,
                style: NCBookText.small,
              ),
              value: on,
              onChanged: (value) async {
                final ok = await chapter.setOn(value);
                if (!ok && mounted) {
                  showNotice(context, '챕터 설정을 저장하지 못했어요.');
                }
              },
            ),
          ),
          if (on) ...[
            const SizedBox(height: 4),
            if (volume == null) ...[
              const Text(
                DiarySettingsScreen.firstPeriodLabel,
                style: NCBookText.body,
              ),
              const SizedBox(height: 2),
              const Text(
                DiarySettingsScreen.firstPeriodNote,
                style: NCBookText.small,
              ),
              const SizedBox(height: 8),
              _periodChips(chosen),
              const SizedBox(height: 12),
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
                  key: const ValueKey('pick-first-start'),
                  // 완성 기준을 고르기 전에는 시작할 수 없다(기본값 없음).
                  onPressed: chosen == null
                      ? null
                      : () => pickFirstVolumeStart(
                          context,
                          library,
                          diaryId: _diaryId,
                        ),
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: const Text(DiarySettingsScreen.pickStartLabel),
                ),
              ),
            ] else ...[
              row(
                DiarySettingsScreen.startDateLabel,
                '${DiarySettingsScreen.day(volume.start)} (챕터 ${volume.number})',
              ),
              row('지금 챕터 기준', volume.period.label),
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
                DiarySettingsScreen.periodLabel,
                style: NCBookText.body,
              ),
              const SizedBox(height: 2),
              const Text(
                DiarySettingsScreen.periodNote,
                style: NCBookText.small,
              ),
              const SizedBox(height: 8),
              _periodChips(next),
              const SizedBox(height: 6),
              Text(
                DiarySettingsScreen.nextVolumeHint(
                  volume,
                  next ?? volume.period,
                ),
                style: NCBookText.small,
              ),
            ],
            if (finished.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('보관한 챕터', style: NCBookText.body),
              for (final done in finished.reversed)
                Text(
                  '챕터 ${done.number} · ${DiarySettingsScreen.day(done.start)} ~ '
                  '${DiarySettingsScreen.day(DiarySettingsScreen.lastDay(done))}'
                  ' · 기록한 날 ${chapter.decoratedDates(done).length}일',
                  style: NCBookText.small,
                ),
            ],
          ],
        ],
      ),
    );
  }

  /// 설정할 다이어리 고르기, 그 다이어리의 이름, 다이어리 삭제(2026-12-10 사용자 요청).
  Widget _diaryCard() {
    final library = widget.library;
    final diaries = library.diaries;
    return PaperPage(
      key: const ValueKey('diary-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            DiarySettingsScreen.diaryPickLabel,
            style: NCBookText.title,
          ),
          const SizedBox(height: 4),
          const Text(
            DiarySettingsScreen.diaryPickNote,
            style: NCBookText.small,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final diary in diaries)
                ChoiceChip(
                  key: ValueKey('settings-diary-${diary.id}'),
                  label: Text(Library.labelOf(diary)),
                  selected: diary.id == _diaryId,
                  onSelected: (_) => _pickDiary(diary.id),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(DiarySettingsScreen.nameTitle, style: NCBookText.body),
          const SizedBox(height: 4),
          const Text(
            '이름만 바뀌고, 이 다이어리의 기록은 그대로예요. ‘설정 저장’을 눌러야 저장돼요.',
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
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey('delete-diary'),
              onPressed: diaries.length > 1 ? _deleteDiary : null,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text(DiarySettingsScreen.deleteDiaryLabel),
            ),
          ),
          if (diaries.length <= 1)
            const Text(
              DiarySettingsScreen.lastDiaryNote,
              style: NCBookText.small,
            ),
        ],
      ),
    );
  }

  /// 오프닝 정원 장식이 따를 다이어리(대화창 선택과 별개). 고른 다이어리가 지워졌으면 알린다.
  Widget _gateCard() {
    final library = widget.library;
    final gate = library.gateDiaryId;
    return PaperPage(
      key: const ValueKey('gate-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(DiarySettingsScreen.gateTitle, style: NCBookText.title),
          const SizedBox(height: 4),
          const Text(DiarySettingsScreen.gateNote, style: NCBookText.small),
          if (library.gateDiaryMissing) ...[
            const SizedBox(height: 6),
            Text(
              DiarySettingsScreen.gateMissingNote(
                Library.labelOf(library.diaryById(gate)!),
              ),
              style: NCBookText.small.copyWith(color: NCColors.cherryBurgundy),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final diary in library.diaries)
                ChoiceChip(
                  key: ValueKey('gate-diary-${diary.id}'),
                  label: Text(Library.labelOf(diary)),
                  selected: diary.id == gate,
                  onSelected: (_) async {
                    final ok = await library.setGateDiary(diary.id);
                    if (!ok && mounted) {
                      showNotice(context, '오프닝 다이어리를 저장하지 못했어요.');
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// 챕터 완성 기준(15일·30일·2개월·6개월·1년·2년). 고르면 바로 저장되고 다음 챕터부터 쓰인다.
  /// [selected] 가 없으면 아무것도 고르지 않은 채로 보인다.
  Widget _periodChips(VolumePeriod? selected) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final period in VolumePeriod.values)
        ChoiceChip(
          key: ValueKey('next-${period.key}'),
          label: Text(period.label),
          selected: selected == period,
          onSelected: (_) async {
            final ok = await widget.library
                .chapterOf(_diaryId)
                .setNextPeriod(period);
            if (!ok && mounted) showNotice(context, '기준을 저장하지 못했어요.');
          },
        ),
    ],
  );

  /// 오늘의 페이지에서 그림을 새로 만들지. 고르면 바로 이 브라우저에 저장된다.
  Widget _todayPictureCard() => PaperPage(
    key: const ValueKey('today-picture'),
    child: Material(
      type: MaterialType.transparency,
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text(
          DiarySettingsScreen.todayPictureTitle,
          style: NCBookText.title,
        ),
        subtitle: const Text(
          DiarySettingsScreen.todayPictureNote,
          style: NCBookText.small,
        ),
        value: widget.library.todayPictureOn,
        onChanged: (on) async {
          final ok = await widget.library.setTodayPictureOn(on);
          if (!ok && mounted) showNotice(context, '그림 설정을 저장하지 못했어요.');
        },
      ),
    ),
  );

  /// 다이어리 커버, 대화창 배경, 캐릭터의 모양과 사진을 한 카드에서 바꾼다(2026-12-07 사용자 요청).
  /// 모양은 고르면 바로, 사진은 올리면 바로 이 브라우저에 저장된다. 대화창의 모양 메뉴와 같은 것을 쓴다.
  Widget _lookCard() => PaperPage(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(DiarySettingsScreen.lookTitle, style: NCBookText.title),
        const SizedBox(height: 4),
        const Text(DiarySettingsScreen.lookNote, style: NCBookText.small),
        const SizedBox(height: 4),
        const Text(DiarySettingsScreen.photoNote, style: NCBookText.small),
        LookEditor(library: widget.library),
      ],
    ),
  );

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
            const PaperPage(
              key: ValueKey('voice-note'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(DiarySettingsScreen.voiceTitle, style: NCBookText.title),
                  SizedBox(height: 4),
                  Text(DiarySettingsScreen.voiceNote, style: NCBookText.small),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ListenableBuilder(
              listenable: widget.library,
              builder: (context, _) => _diaryCard(),
            ),
            const SizedBox(height: 14),
            ListenableBuilder(
              listenable: widget.library,
              builder: (context, _) => _gateCard(),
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
            ListenableBuilder(
              listenable: widget.library,
              builder: (context, _) => _volumeCard(),
            ),
            const SizedBox(height: 18),
            ListenableBuilder(
              listenable: widget.library,
              builder: (context, _) => _todayPictureCard(),
            ),
            const SizedBox(height: 18),
            // 모양과 사진은 한 카드에서 바꾼다(2026-12-07 사용자 요청). 고르면 바로 저장된다.
            ListenableBuilder(
              listenable: widget.library,
              builder: (context, _) => _lookCard(),
            ),
            const SizedBox(height: 18),
            // '설정 저장'은 삭제 카드 바로 위에 둔다(2026-12-07 사용자 요청).
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? '저장 중…' : DiarySettingsScreen.saveLabel),
            ),
            const SizedBox(height: 18),
            PaperPage(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    DiarySettingsScreen.deleteTitle,
                    style: NCBookText.title,
                  ),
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
