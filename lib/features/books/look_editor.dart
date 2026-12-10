import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/look.dart';
import '../../services/library.dart';
import '../../widgets/paper_page.dart';
import '../call/rising_words.dart' show StandingFigure;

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

/// 다이어리 커버·대화창 배경·캐릭터의 모양 고르기와 사진 올리기.
/// 설정의 ‘모양 바꾸기’ 카드와 대화창의 모양 메뉴가 같은 것을 쓴다(2026-12-10).
/// 고르면 바로 이 브라우저에 저장된다.
class LookEditor extends StatefulWidget {
  const LookEditor({
    super.key,
    required this.library,
    this.slots = const [LookSlot.cover, LookSlot.sky, LookSlot.companion],
  });

  static const coverLabel = '다이어리 커버';
  static const skyLabel = '대화창 배경';
  static const companionLabel = '캐릭터';
  static const uploadLabel = '사진 올리기';
  static const replaceLabel = '사진 바꾸기';
  static const defaultImageLabel = '기본 이미지로';

  final Library library;

  /// 보여 줄 자리. 대화창에서는 배경과 캐릭터만.
  final List<LookSlot> slots;

  @override
  State<LookEditor> createState() => _LookEditorState();
}

class _LookEditorState extends State<LookEditor> {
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

  Widget _chips<T>(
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

  Widget _choices(LookSlot slot) {
    final library = widget.library;
    return switch (slot) {
      LookSlot.cover => _chips<BookKind>(
        BookKind.values,
        library.diaryCover,
        (v) => v.title,
        (v) => library.setLook(cover: v),
      ),
      LookSlot.sky => _chips<ChatSky>(
        ChatSky.values,
        library.chatSky,
        (v) => v.label,
        (v) => library.setLook(sky: v),
      ),
      LookSlot.companion => _chips<Companion>(
        Companion.values,
        library.companion,
        (v) => v.label,
        (v) => library.setLook(companion: v),
      ),
    };
  }

  static String _title(LookSlot slot) => switch (slot) {
    LookSlot.cover => LookEditor.coverLabel,
    LookSlot.sky => LookEditor.skyLabel,
    LookSlot.companion => LookEditor.companionLabel,
  };

  /// 한 자리(커버·배경·캐릭터)의 지금 모습 미리보기, 모양 고르기, 사진 올리기·되돌리기.
  Widget _section(LookSlot slot) {
    final image = widget.library.lookImage(slot);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_title(slot), style: NCBookText.body),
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
                                ? LookEditor.uploadLabel
                                : LookEditor.replaceLabel,
                          ),
                        ),
                        TextButton(
                          key: ValueKey('reset-${slot.key}'),
                          onPressed: image == null
                              ? null
                              : () => _resetLook(slot),
                          child: const Text(LookEditor.defaultImageLabel),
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
          _choices(slot),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.library,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final slot in widget.slots) _section(slot)],
      ),
    );
  }
}

/// 대화창 연필 아이콘이 여는 작은 패널(2026-12-10 사용자 요청): 캐릭터, 대화창 배경, 이번 기록을 저장할 다이어리.
/// 캐릭터·배경은 설정의 ‘모양 바꾸기’와 같은 [LookEditor] 라 고르면 바로 저장된다.
/// 다이어리는 [diaryId] 가 지금 선택이고, 고르면 [onDiary] 로 알린다(저장은 부르는 쪽이 한다).
Future<void> showLookSheet(
  BuildContext context,
  Library library, {
  String? diaryId,
  ValueChanged<String>? onDiary,
}) {
  var selected = diaryId;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: NCColors.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
    ),
    builder: (sheet) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, scroll) => SingleChildScrollView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(LookSheet.title, style: NCBookText.title),
                ),
                IconButton(
                  tooltip: LookSheet.closeLabel,
                  onPressed: () => Navigator.pop(sheet),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            if (onDiary != null)
              StatefulBuilder(
                builder: (context, setSheet) => _DiaryChoice(
                  library: library,
                  selected: selected ?? library.defaultDiaryId,
                  onChanged: (id) {
                    setSheet(() => selected = id);
                    onDiary(id);
                  },
                ),
              ),
            const SizedBox(height: 14),
            const Text(LookSheet.note, style: NCBookText.small),
            LookEditor(
              key: const ValueKey('look-sheet'),
              library: library,
              slots: const [LookSlot.companion, LookSlot.sky],
            ),
          ],
        ),
      ),
    ),
  );
}

/// 이번 기록을 저장할 다이어리 고르기. 지금 선택은 체크 표시와 굵은 테두리로 보인다.
class _DiaryChoice extends StatelessWidget {
  const _DiaryChoice({
    required this.library,
    required this.selected,
    required this.onChanged,
  });

  final Library library;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        const Text(LookSheet.diaryLabel, style: NCBookText.body),
        const SizedBox(height: 2),
        const Text(LookSheet.diaryNote, style: NCBookText.small),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final diary in library.diaries)
              ChoiceChip(
                key: ValueKey('chat-diary-${diary.id}'),
                label: Text(Library.labelOf(diary)),
                selected: diary.id == selected,
                onSelected: (_) => onChanged(diary.id),
              ),
          ],
        ),
      ],
    );
  }
}

/// 대화창 모양 메뉴의 문구.
abstract final class LookSheet {
  static const title = '대화창 설정';
  static const note =
      '캐릭터와 대화창 배경은 고르면 바로 바뀌고 이 브라우저에 저장돼요. 설정의 ‘모양 바꾸기’와 같은 설정이에요.';
  static const diaryLabel = '이번 기록을 저장할 다이어리';
  static const diaryNote =
      '아직 저장하지 않은 이 대화만 이 다이어리에 저장돼요. 이미 저장한 기록은 옮기지 않아요. 다음 대화도 이 다이어리로 시작해요.';
  static const closeLabel = '닫기';
}
