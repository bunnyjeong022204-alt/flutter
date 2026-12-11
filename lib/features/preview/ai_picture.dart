import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../widgets/paper_page.dart';
import '../../models/story.dart';
import '../../services/ai_service.dart';
import '../../services/library.dart';
import '../../services/picture_service.dart';
import '../../services/picture_shrink.dart';

/// AI 그림 만들기(2026-12-11 사용자 결정). 앱 서버를 거쳐 Cloudflare Workers AI 무료 플랜으로
/// 그림 한 장을 받는다. 다시 시도하거나 다른(유료) 모델로 바꾸지 않는다. 실패하면 털실 그림을 둔다.
abstract final class AiPicture {
  static const makingText = '그림을 만들고 있어요';
  static const makingNote =
      '기록의 글을 그림 서버로 보내 그리고 있어요. 30초쯤 걸릴 수 있어요. 사진은 보내지 않아요.';
  static const cancelLabel = '그만두기';
  static const doneNotice = 'AI 그림을 만들어 이 기록에 넣었어요.';
  static const cancelledNotice = '그림 만들기를 그만뒀어요. 지금 그림은 그대로예요.';
  static const saveFailedNotice = '그림을 이 브라우저에 저장하지 못했어요. 지금 그림은 그대로예요.';
  static const yarnNote = '털실 그림으로 보여 드려요.';
  static const keptNote = '지금 그림은 그대로예요.';

  /// 이 서비스로 그림을 만들 수 있는지. 시험용 가짜 서비스는 만들지 않는다.
  static PictureMaker? makerOf(AiService service) =>
      service is PictureMaker ? service as PictureMaker : null;

  /// 실패한 까닭마다 다른 안내.
  static String failureText(PictureFailure kind) => switch (kind) {
    PictureFailure.notConfigured => '그림 서버가 아직 준비되지 않았어요.',
    PictureFailure.limit =>
      '오늘 쓸 수 있는 무료 그림 한도에 닿았어요. 내일 오전 9시 이후 다시 만들 수 있어요.',
    PictureFailure.timeout => '그림을 만드는 데 너무 오래 걸려 멈췄어요.',
    PictureFailure.badResponse => '그림 서버의 응답이 올바르지 않아 쓰지 않았어요.',
    PictureFailure.unavailable => '그림 서버를 지금 쓸 수 없어요.',
    PictureFailure.busy => '그림 요청이 너무 잦아요. 잠시 뒤 다시 해 주세요.',
    PictureFailure.connection => '앱 서버에 연결하지 못했어요.',
  };
}

/// 그림 만들기의 결과. [imageId] 가 있으면 이 브라우저에 저장까지 끝났다.
class AiPictureResult {
  const AiPictureResult._({this.imageId, this.notice});

  final String? imageId;

  /// 실패·그만둠 안내. 성공했으면 null.
  final String? notice;
}

/// 기다리는 창을 띄우고 그림을 받아 줄여서 이 브라우저에 저장한다. 사용자는 기다리거나 그만둘 수 있다.
/// 그만두면 늦게 온 그림은 버린다. 저장이 끝나기 전에는 다 됐다고 하지 않는다.
Future<AiPictureResult> makeAiPicture(
  BuildContext context, {
  required PictureMaker maker,
  required Library library,
  required String sessionId,
  required String diaryId,
  required DateTime date,
  required String title,
  required String body,
  SceneSpec? scene,
  bool keepsCurrent = false,
}) async {
  final request = maker.makePicture(
    sessionId: sessionId,
    diaryId: diaryId,
    date: date,
    title: title,
    body: body,
    scene: scene,
  );
  // 결과를 바로 받아 둔다. 창이 뜨기 전에 실패해도 놓치지 않고, 그만둔 뒤 온 결과는 버린다.
  final settled = request.then<Object>(
    (bytes) => bytes,
    onError: (Object e) => e is PictureException
        ? e
        : const PictureException(PictureFailure.unavailable, ''),
  );
  final outcome = await showDialog<Object?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _WaitDialog(result: settled),
  );
  if (outcome is PictureException) {
    return AiPictureResult._(
      notice:
          '${AiPicture.failureText(outcome.kind)} '
          '${keepsCurrent ? AiPicture.keptNote : AiPicture.yarnNote}',
    );
  }
  if (outcome is! Uint8List) {
    // 그만뒀다. 늦게 와도 쓰지 않는다.
    return const AiPictureResult._(notice: AiPicture.cancelledNotice);
  }
  final small = await shrinkPicture(outcome);
  final id = await library.savePicture(small);
  if (id == null) {
    return const AiPictureResult._(notice: AiPicture.saveFailedNotice);
  }
  return AiPictureResult._(imageId: id);
}

class _WaitDialog extends StatefulWidget {
  const _WaitDialog({required this.result});

  /// 그림 바이트 또는 [PictureException]. 실패하지 않는다.
  final Future<Object> result;

  @override
  State<_WaitDialog> createState() => _WaitDialogState();
}

class _WaitDialogState extends State<_WaitDialog> {
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    widget.result.then(_close);
  }

  void _close(Object? result) {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            const Text(AiPicture.makingText, style: NCBookText.title),
            const SizedBox(height: 8),
            const Text(
              AiPicture.makingNote,
              textAlign: TextAlign.center,
              style: NCBookText.small,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _close(null),
            child: const Text(AiPicture.cancelLabel),
          ),
        ],
      ),
    );
  }
}
