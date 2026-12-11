import 'dart:typed_data';

import '../models/story.dart';

/// AI 그림을 만들지 못한 까닭. 화면이 경우마다 다른 안내를 보여 준다(2026-12-11 사용자 요청).
enum PictureFailure {
  /// 서버에 그림용 키가 없다.
  notConfigured,

  /// 오늘의 무료 한도에 닿았다.
  limit,

  /// 너무 오래 걸려 멈췄다.
  timeout,

  /// 서버나 그림 서비스의 응답을 읽지 못했다.
  badResponse,

  /// 그림 서비스를 지금 쓸 수 없다.
  unavailable,

  /// 요청이 너무 잦다.
  busy,

  /// 앱 서버에 연결하지 못했다.
  connection,
}

/// 사용자에게 그대로 보여 줄 짧은 안내와 그 까닭.
class PictureException implements Exception {
  const PictureException(this.kind, this.message);

  final PictureFailure kind;
  final String message;

  @override
  String toString() => message;
}

/// 기록의 글로 AI 그림 한 장을 만든다. 앱 서버를 거쳐 Cloudflare Workers AI 무료 플랜으로 요청하고,
/// 키는 서버에만 있다. 사진·사진 스티커·이 기기의 그림은 보내지 않는다.
abstract interface class PictureMaker {
  /// [diaryId]·[date] 는 이 그림을 붙일 기록(다이어리별 날짜 기록)을 가리킨다.
  /// 성공하면 JPEG 또는 PNG 바이트. 실패하면 [PictureException].
  Future<Uint8List> makePicture({
    required String sessionId,
    required String diaryId,
    required DateTime date,
    required String title,
    required String body,
    SceneSpec? scene,
  });
}
