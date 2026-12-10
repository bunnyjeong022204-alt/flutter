import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';

import '../../models/look.dart';
import '../../models/volume.dart';
import '../../services/library.dart';
import '../../services/sound_service.dart';
import '../../widgets/paper_page.dart';
import '../call/rising_words.dart' show StandingFigure;
import '../garden/gate_screen.dart' show pickFirstVolumeStart;
import '../../services/analytics.dart';

/// 겉모습 사진 한 장을 고른다. 고르지 않으면 null.
typedef LookPhotoPicker = Future<Uint8List?> Function(LookSlot slot);

/// 갤러리에서 사진 한 장. 자리마다 정한 크기 안으로 기기에서 줄인 뒤 저장한다.
Future<Uint8List?> pickLookPhoto(LookSlot slot) async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: slot.maxSide.toDouble(),
    maxHeight: slot.maxSide.toDouble(),
    imageQuality: 85,
  );
  return file?.readAsBytes();
}

/// 시험에서만 바꾼다.
@visibleForTesting
LookPhotoPicker lookPhotoPicker = pickLookPhoto;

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
  static const lookNote = '모양을 고르거나 사진을 올리면 바로 바뀌고 이 기기에 저장돼요. 기록은 그대로예요.';
  static const coverLabel = '다이어리 커버';
  static const skyLabel = '대화창 배경';
  static const companionLabel = '캐릭터';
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

  static const deleteTitle = '삭제';
  static const photoNote =
      '올린 사진은 밖으로 보내지 않고 이 기기에만 저장해요. 암호화하지 않아요. 모든 기록 삭제로는 지워지지 않고, '
      '‘기본 이미지로’를 누르면 지워져요.';
  static const uploadLabel = '사진 올리기';
  static const replaceLabel = '사진 바꾸기';
  static const defaultImageLabel = '기본 이미지로';

  /// 실제 저장·전송 방식과 맞춘 안내. 사진은 어디로도 보내지 않는다.
  static const storageNote =
      '저장한 글·그림·대화·사진과 설정은 이 기기에만 보관돼요. 웹에서는 브라우저의 사이트 데이터를 지우면 함께 사라질 수 있어요. '
      '암호화하지 않아요.';
  static const sendingNote =
      '사진 파일과 녹음 소리는 서버로 보내지 않아요. 대화 글과 선택된 관련 기록 일부는 '
      'Render 앱 서버를 거쳐 Google Gemini 무료 등급으로 전송돼 답변에 사용돼요. '
      'Google은 무료 등급에 입력된 내용을 제품 개선에 사용할 수 있어요. 페이지 글과 그림 장면은 '
      'Render 서버의 무료 규칙으로 처리해요. 무료 한도에 닿으면 AI 답변 요청을 멈추며 결제를 시도하지 않아요. '
      'Render 무료 서버가 잠들면 다시 깨어나는 첫 요청에 약 1분 걸릴 수 있어요. '
      '음성 입력은 브라우저 또는 Android 기기 안에서 글로 바꿔요. 인식된 글을 보내면 위 대화 경로로 전송돼요. '
      '기기 안 음성 답변을 사용할 수 없는 기기에서는 답을 글로 확인해 주세요.';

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
    if (deleted) Analytics.allDeleted();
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
          const SizedBox(height: 4),
          const Text(
            DiarySettingsScreen.volumeCardInvite,
            style: NCBookText.small,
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

  /// 다이어리 커버, 대화창 배경, 캐릭터의 모양과 사진을 한 카드에서 바꾼다(2026-12-07 사용자 요청).
  /// 모양은 고르면 바로, 사진은 올리면 바로 이 브라우저에 저장된다.
  Widget _lookCard() {
    final library = widget.library;
    Widget chips<T>(
      List<T> values,
      T selected,
      String Function(T) label,
      Future<bool> Function(T) pick,
    ) => Wrap(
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
    );
    return PaperPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(DiarySettingsScreen.lookTitle, style: NCBookText.title),
          const SizedBox(height: 4),
          const Text(DiarySettingsScreen.lookNote, style: NCBookText.small),
          const SizedBox(height: 4),
          const Text(DiarySettingsScreen.photoNote, style: NCBookText.small),
          _lookSection(
            LookSlot.cover,
            DiarySettingsScreen.coverLabel,
            chips<BookKind>(
              BookKind.values,
              library.diaryCover,
              (v) => v.title,
              (v) => library.setLook(cover: v),
            ),
          ),
          _lookSection(
            LookSlot.sky,
            DiarySettingsScreen.skyLabel,
            chips<ChatSky>(
              ChatSky.values,
              library.chatSky,
              (v) => v.label,
              (v) => library.setLook(sky: v),
            ),
          ),
          _lookSection(
            LookSlot.companion,
            DiarySettingsScreen.companionLabel,
            chips<Companion>(
              Companion.values,
              library.companion,
              (v) => v.label,
              (v) => library.setLook(companion: v),
            ),
          ),
        ],
      ),
    );
  }

  bool _pickingPhoto = false;

  /// 받침에 따라 '을' / '를'을 붙인다.
  static String _object(String word) {
    final last = word.codeUnitAt(word.length - 1);
    final hasFinal =
        last >= 0xAC00 && last <= 0xD7A3 && (last - 0xAC00) % 28 != 0;
    return '$word${hasFinal ? '을' : '를'}';
  }

  Future<void> _uploadLook(LookSlot slot) async {
    if (_pickingPhoto) return;
    _pickingPhoto = true;
    try {
      final bytes = await lookPhotoPicker(slot);
      if (bytes == null || !mounted) return;
      final ok = await widget.library.setLookImage(slot, bytes);
      if (!mounted) return;
      showNotice(
        context,
        ok
            ? '${_object(slot.label)} 바꿨어요.'
            : '사진을 저장하지 못했어요. 다른 사진(${Library.maxLookImageBytes ~/ (1024 * 1024)}MB 이하)을 골라 주세요.',
      );
    } on Exception {
      if (mounted) showNotice(context, '사진을 열지 못했어요.');
    } finally {
      _pickingPhoto = false;
    }
  }

  Future<void> _resetLook(LookSlot slot) async {
    final ok = await widget.library.clearLookImage(slot);
    if (!mounted) return;
    showNotice(
      context,
      ok ? '${_object(slot.label)} 기본 이미지로 되돌렸어요.' : '되돌리지 못했어요.',
    );
  }

  /// 사진을 올리지 않은 자리에 지금 쓰는 기본 모양을 작게 보여 준다.
  Widget _defaultPreview(LookSlot slot) {
    final library = widget.library;
    return switch (slot) {
      LookSlot.sky => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: library.chatSky.colors,
          ),
        ),
      ),
      LookSlot.companion => switch (library.companion) {
        Companion.girl => Image.asset(
          StandingFigure.characterAsset,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
        final other => Center(
          child: Text(
            other.label,
            textAlign: TextAlign.center,
            style: NCBookText.small,
          ),
        ),
      },
      LookSlot.cover => Padding(
        padding: const EdgeInsets.all(4),
        child: Image.asset(
          library.diaryCover.photo,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      ),
    };
  }

  /// 한 자리(커버·배경·캐릭터)의 지금 모습 미리보기, 모양 고르기, 사진 올리기·되돌리기.
  Widget _lookSection(LookSlot slot, String title, Widget choices) {
    final image = widget.library.lookImage(slot);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: NCBookText.body),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                key: ValueKey('preview-${slot.key}'),
                width: 64,
                height: 64,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: NCColors.cream,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: NCColors.botEdge),
                ),
                child: image == null
                    ? _defaultPreview(slot)
                    : Image.memory(
                        image.bytes,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        semanticLabel: '${slot.label} 사진',
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      image == null ? '지금: 기본 모양' : '지금: 올린 사진',
                      style: NCBookText.small,
                    ),
                    Wrap(
                      spacing: 4,
                      children: [
                        TextButton(
                          key: ValueKey('upload-${slot.key}'),
                          onPressed: () => _uploadLook(slot),
                          child: Text(
                            image == null
                                ? DiarySettingsScreen.uploadLabel
                                : DiarySettingsScreen.replaceLabel,
                          ),
                        ),
                        TextButton(
                          key: ValueKey('reset-${slot.key}'),
                          onPressed: image == null
                              ? null
                              : () => _resetLook(slot),
                          child: const Text(
                            DiarySettingsScreen.defaultImageLabel,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // 사진을 올려 두면 사진이 보이고, 고른 모양은 '기본 이미지로'를 누른 뒤에 보인다.
          if (image != null)
            const Text(
              '사진을 올려 두는 동안에는 아래 모양 대신 사진이 보여요.',
              style: NCBookText.small,
            ),
          choices,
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
            ListenableBuilder(
              listenable: widget.library,
              builder: (context, _) => _volumeCard(),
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
