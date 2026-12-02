import 'package:material_ui/material_ui.dart';

import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../widgets/paper_page.dart';
import 'edit_page_screen.dart';

const editedNotice = '수정했어요. 일기책과 그림책에 함께 반영돼요.';
const redrawnNotice = '그림을 새로 수놓았어요.';

/// 글을 고친다. 많이 바뀌었으면 그림을 다시 만들지 묻는다. 그림은 스스로 바뀌지 않는다.
Future<void> editRecord(
  BuildContext context, {
  required Library library,
  required AiService aiService,
  required String recordId,
}) async {
  final before = library.recordById(recordId);
  if (before == null) return;
  final saved = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => EditPageScreen(library: library, record: before),
    ),
  );
  if (saved != true || !context.mounted) return;
  showNotice(context, editedNotice);

  final after = library.recordById(recordId);
  if (after == null || !changedALot(before.page.body, after.page.body)) return;
  final redraw = await confirmAction(
    context,
    message: '글이 많이 바뀌었어요. 그림도 새 글에 맞춰 다시 만들까요?',
    action: '다시 만들기',
  );
  if (redraw && context.mounted) {
    await redrawRecord(
      context,
      library: library,
      aiService: aiService,
      recordId: recordId,
    );
  }
}

/// 사용자가 고른 때에만 그림을 새로 만든다.
Future<void> redrawRecord(
  BuildContext context, {
  required Library library,
  required AiService aiService,
  required String recordId,
}) async {
  final record = library.recordById(recordId);
  if (record == null) return;
  showNotice(context, '다시 수놓고 있어요…');
  try {
    final made = await aiService.createScene(
      recordId,
      record.page.title,
      record.page.body,
    );
    // 기다리는 동안 지웠거나 고쳤을 수 있다.
    final current = library.recordById(recordId);
    if (current == null) return;
    final seed = current.page.seed + 1;
    final saved = await library.save(
      current.withPage(
        current.page.copyWith(
          scene: made.scene,
          seed: seed,
          isMock: current.page.isMock || made.isMock,
        ),
        DateTime.now(),
      ),
    );
    if (context.mounted) {
      showNotice(context, saved ? redrawnNotice : '그림을 저장하지 못했어요.');
    }
  } on AiException catch (e) {
    if (context.mounted) showNotice(context, e.message);
  }
}

/// 두 글에서 함께 나오는 두 글자 묶음이 절반에 못 미치면 많이 바뀐 것으로 본다.
bool changedALot(String before, String after) {
  Set<String> pairs(String text) {
    final plain = text.replaceAll(RegExp(r'\s+'), '');
    return {
      for (var i = 0; i + 1 < plain.length; i++) plain.substring(i, i + 2),
    };
  }

  final a = pairs(before);
  final b = pairs(after);
  if (a.isEmpty || b.isEmpty) return a.length != b.length;
  final shared = a.intersection(b).length;
  return shared / a.union(b).length < 0.5;
}
