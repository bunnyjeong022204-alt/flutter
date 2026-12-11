import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../models/story.dart';
import '../../widgets/open_book.dart';
import '../../widgets/paper_page.dart';

/// 같은 날짜에 이미 그림이 있을 때, 이 날짜에 남길 그림 한 장.
enum PictureChoice { existing, fresh }

/// 기존 그림과 새 그림을 나란히 미리 보고 하나를 고른다. 닫으면 null.
Future<PictureChoice?> showPictureChoice(
  BuildContext context, {
  required StoryPage existing,
  required StoryPage fresh,
  required PictureChoice current,
}) {
  return showModalBottomSheet<PictureChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: NCColors.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
    ),
    builder: (_) =>
        PictureChoiceSheet(existing: existing, fresh: fresh, current: current),
  );
}

class PictureChoiceSheet extends StatelessWidget {
  const PictureChoiceSheet({
    super.key,
    required this.existing,
    required this.fresh,
    required this.current,
  });

  static const title = '이 날짜의 그림 고르기';
  static const hint = '고른 그림 한 장만 이 날짜의 그림으로 저장돼요. 글은 그대로 이어 붙어요.';
  static const existingLabel = '기존 그림';
  static const freshLabel = '새 그림';

  static String labelOf(PictureChoice choice) =>
      choice == PictureChoice.existing ? existingLabel : freshLabel;

  final StoryPage existing;
  final StoryPage fresh;
  final PictureChoice current;

  @override
  Widget build(BuildContext context) {
    Widget option(PictureChoice choice, StoryPage page) {
      final selected = choice == current;
      final label = labelOf(choice);
      return Semantics(
        button: true,
        selected: selected,
        label: '$label 고르기',
        excludeSemantics: true,
        child: InkWell(
          onTap: () => Navigator.pop(context, choice),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: selected ? NCColors.cherryBurgundy : NCColors.botEdge,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 18,
                      color: NCColors.cherryBurgundy,
                    ),
                    const SizedBox(width: 6),
                    Text(label, style: NCBookText.title),
                  ],
                ),
                const SizedBox(height: 6),
                PictureSpread(
                  scene: page.shownScene,
                  imageId: page.shownImageId,
                  seed: page.seed,
                  style: page.style,
                  label: '$label 미리보기',
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(title, style: NCBookText.title),
          const SizedBox(height: 4),
          const Text(hint, style: NCBookText.small),
          const SizedBox(height: 12),
          option(PictureChoice.existing, existing),
          const SizedBox(height: 12),
          option(PictureChoice.fresh, fresh),
        ],
      ),
    );
  }
}
