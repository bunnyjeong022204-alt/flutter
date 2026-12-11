import 'package:material_ui/material_ui.dart';

import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../widgets/paper_page.dart';
import '../decorate/decorate_sheet.dart';
import '../preview/ai_picture.dart';
import 'edit_page_screen.dart';

const editedNotice = '수정했어요. 다이어리에 반영돼요.';
const redrawnNotice = '그림을 새로 수놓았어요.';
const pictureDroppedNotice = '그림을 버렸어요. 글은 그대로예요.';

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
  // 그림 없이 둔 페이지는 그림을 다시 만들지 묻지 않는다.
  if (after.page.noPicture) return;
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

/// 이 페이지의 그림 화풍만 바꾼다. 장면과 글은 그대로다.
Future<void> setPageStyle(
  BuildContext context, {
  required Library library,
  required String recordId,
  required PictureStyle style,
}) async {
  final record = library.recordById(recordId);
  if (record == null || record.page.style == style) return;
  final saved = await library.save(
    record.withPage(record.page.copyWith(style: style), DateTime.now()),
  );
  if (!saved && context.mounted) showNotice(context, '화풍을 저장하지 못했어요.');
}

/// 사용자가 고른 때에만 그림을 새로 만든다. 대화창의 그림 테마와 같은 칸에서 조건을 고르고 미리 본 뒤,
/// 적용했을 때만 저장한다. 취소하거나 실패하면 지금 그림이 그대로 남는다.
Future<void> redrawRecord(
  BuildContext context, {
  required Library library,
  required AiService aiService,
  required String recordId,
}) async {
  final record = library.recordById(recordId);
  if (record == null) return;
  final picked = await showDecorateSheet(
    context,
    style: record.page.style,
    seed: record.page.seed,
    draw: (choices) {
      // 기다리는 사이 글을 고쳤을 수 있어 지금의 글로 그린다.
      final page = library.recordById(recordId)?.page ?? record.page;
      return aiService.createScene(
        recordId,
        page.title,
        page.body,
        decor: choices,
      );
    },
  );
  if (picked == null) return;
  // 그릴 수 있는 것이 없는 요청이면 다른 그림으로 바꾸지 않고 안내만 한 번 한다.
  if (picked.scene.blocked) {
    if (context.mounted) showNotice(context, wishUnmetText(picked.scene.unmet));
    return;
  }
  // 패널을 연 사이 지웠을 수 있다.
  var current = library.recordById(recordId);
  if (current == null) return;
  // 고른 장면으로 AI 그림을 만든다(2026-12-11 사용자 결정). 다이어리에서는 오늘의 페이지 그림
  // 설정과 상관없이 만들 수 있다. 실패하거나 그만두면 지금 AI 그림은 그대로 두고,
  // AI 그림이 없던 기록에는 고른 털실 그림을 넣는다.
  String? imageId;
  String? pictureNotice;
  final maker = AiPicture.makerOf(aiService);
  if (maker != null && context.mounted) {
    final result = await makeAiPicture(
      context,
      maker: maker,
      library: library,
      sessionId: recordId,
      diaryId: current.diaryId ?? library.defaultDiaryId,
      date: current.date,
      title: current.page.title,
      body: current.page.body,
      scene: picked.scene,
      keepsCurrent: current.page.shownImageId != null,
    );
    imageId = result.imageId;
    pictureNotice = result.notice;
    current = library.recordById(recordId);
    if (current == null) {
      if (imageId != null) await library.discardPicture(imageId);
      return;
    }
    if (imageId == null && current.page.shownImageId != null) {
      if (context.mounted && pictureNotice != null) {
        showNotice(context, pictureNotice);
      }
      return;
    }
  }
  final saved = await library.save(
    current.withPage(
      current.page.copyWith(
        scene: picked.scene,
        seed: picked.seed,
        isMock: current.page.isMock || picked.isMock,
        noPicture: false,
        // 새 그림이 저장된 뒤에야 앞의 AI 그림이 치워진다.
        imageId: imageId,
        clearImage: imageId == null,
      ),
      DateTime.now(),
    ),
  );
  if (!saved && imageId != null) await library.discardPicture(imageId);
  if (context.mounted) {
    final unmet = picked.scene.unmet;
    showNotice(
      context,
      !saved
          ? '그림을 저장하지 못했어요.'
          : imageId != null
          ? AiPicture.doneNotice
          : pictureNotice ??
                (unmet.isEmpty
                    ? redrawnNotice
                    : '$redrawnNotice ${wishUnmetText(unmet)}'),
    );
  }
}

/// 이 날짜의 그림을 버린다(2026-12-10 사용자 요청). 글·꾸밈·사진은 그대로이고,
/// ‘그림 만들기’로 다시 만들 수 있다.
Future<void> dropPicture(
  BuildContext context, {
  required Library library,
  required String recordId,
}) async {
  final ok = await confirmAction(
    context,
    message: '이 날짜의 그림을 버릴까요? 글과 꾸밈은 그대로예요. ‘그림 만들기’로 새 그림을 만들 수 있어요.',
    action: '그림 버리기',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  final current = library.recordById(recordId);
  if (current == null) return;
  final saved = await library.save(
    current.withPage(current.page.copyWith(noPicture: true), DateTime.now()),
  );
  if (context.mounted) {
    showNotice(context, saved ? pictureDroppedNotice : '그림을 버리지 못했어요.');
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
