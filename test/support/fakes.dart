import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueChanged;

import 'package:night_call/features/decorate/decor_choices.dart';
import 'package:night_call/models/chat_message.dart';
import 'package:night_call/models/story.dart';
import 'package:night_call/services/ai_service.dart';
import 'package:night_call/services/memory_recall.dart';
import 'package:night_call/services/picture_service.dart';
import 'package:night_call/services/sound_service.dart';
import 'package:night_call/services/voice_service.dart';

const cafeScene = SceneSpec(
  description: '카페에서 웃는 두 사람',
  background: 'cafe',
  weather: 'clear',
  objects: ['person', 'person', 'cup'],
);

const rainScene = SceneSpec(
  description: '비 오는 길의 두 사람',
  background: 'street',
  weather: 'rain',
  objects: ['person', 'person', 'umbrella'],
);

DailyRecord record({
  required DateTime date,
  String title = '쏟아진 라떼',
  String body = '친구와 카페에서 한참 웃었다.',
}) => DailyRecord(
  id: 'record_${dateKey(date)}',
  date: date,
  page: StoryPage(
    title: title,
    body: body,
    scene: cafeScene,
    seed: 0,
    isMock: false,
  ),
  conversation: const [ChatMessage(ChatRole.user, '카페에 갔어요')],
  updatedAt: date,
);

class FakeAi implements AiService {
  bool mock = false;

  /// checkMockMode 가 던질 안내(예: 로컬 AI가 꺼져 있음).
  String? startNotice;

  final requests = <List<ChatMessage>>[];

  /// 화면이 넘긴 '만드는 중인 답' 콜백. 테스트에서 불러 흉내 낸다.
  final partials = <ValueChanged<String>?>[];
  final sessions = <String>[];
  final _replies = <Completer<AiReply>>[];

  final pageRequests = <List<ChatMessage>>[];
  final _pages = <Completer<GeneratedPage>>[];

  final sceneRequests = <({String title, String body})>[];
  final decorRequests = <DecorChoices?>[];
  final _scenes = <Completer<GeneratedScene>>[];

  /// 답장 요청마다 함께 온 지난 기록과 대화 날짜.
  final memoryRequests = <List<MemorySnippet>>[];
  final todayRequests = <DateTime?>[];

  @override
  Future<bool> checkMockMode() async {
    final notice = startNotice;
    if (notice != null) throw AiException(notice);
    return mock;
  }

  @override
  Future<AiReply> sendMessage(
    String sessionId,
    List<ChatMessage> history, {
    List<MemorySnippet> memories = const [],
    DateTime? today,
    ValueChanged<String>? onPartial,
  }) {
    partials.add(onPartial);
    memoryRequests.add(memories);
    todayRequests.add(today);
    sessions.add(sessionId);
    requests.add(history);
    final completer = Completer<AiReply>();
    _replies.add(completer);
    return completer.future;
  }

  @override
  Future<GeneratedPage> createPage(
    String sessionId,
    List<ChatMessage> history,
  ) {
    pageRequests.add(history);
    final completer = Completer<GeneratedPage>();
    _pages.add(completer);
    return completer.future;
  }

  @override
  Future<GeneratedScene> createScene(
    String sessionId,
    String title,
    String body, {
    DecorChoices? decor,
  }) {
    sceneRequests.add((title: title, body: body));
    decorRequests.add(decor);
    final completer = Completer<GeneratedScene>();
    _scenes.add(completer);
    return completer.future;
  }

  void reply(String text) =>
      _replies.removeAt(0).complete(AiReply(text, isMock: mock));

  void fail(String message) =>
      _replies.removeAt(0).completeError(AiException(message));

  void page({
    String title = '쏟아진 라떼',
    String body = '친구와 카페에서 한참 웃었다.',
    String? supportNotice,
  }) => _pages
      .removeAt(0)
      .complete(
        GeneratedPage(
          title: title,
          body: body,
          scene: cafeScene,
          isMock: mock,
          supportNotice: supportNotice,
        ),
      );

  void failPage(String message) =>
      _pages.removeAt(0).completeError(AiException(message));

  void scene([SceneSpec spec = rainScene]) =>
      _scenes.removeAt(0).complete(GeneratedScene(spec, isMock: mock));

  void failScene(String message) =>
      _scenes.removeAt(0).completeError(AiException(message));
}

class FakeSound implements SoundPlayer {
  int plays = 0;

  @override
  Future<void> playConnection() async => plays++;

  @override
  Future<void> dispose() async {}
}

/// 받아쓰기·읽어 주기를 흉내 낸다. 시험이 들은 글과 끝을 직접 넘긴다.
class FakeVoice implements VoiceService {
  FakeVoice({
    this.support = ListenSupport.ready,
    this.canSpeak = true,
    this.installs = true,
    this.speaks = true,
  });

  /// 기기 안 받아쓰기 상태. 언어팩을 받으면 ready 로 바뀐다.
  ListenSupport support;
  final bool canSpeak;

  /// 언어팩 받기가 성공하는지, 소리 만들기가 성공하는지.
  final bool installs;
  final bool speaks;
  int installCalls = 0;
  int prepares = 0;

  @override
  Future<ListenSupport> checkListening() async => support;

  @override
  Future<bool> installListening() async {
    installCalls++;
    if (installs) support = ListenSupport.ready;
    return installs;
  }

  @override
  Future<bool> checkSpeaking() async => canSpeak;

  @override
  void prepareSpeaking() => prepares++;

  void Function(String)? _onText;
  void Function(String, VoiceError?)? _onDone;
  final spoken = <String>[];
  int stops = 0;

  bool get listening => _onDone != null;

  @override
  void listen({
    required void Function(String text) onText,
    required void Function(String text, VoiceError? error) onDone,
  }) {
    _onText = onText;
    _onDone = onDone;
  }

  String _heard = '';

  void hear(String text) {
    _heard = text;
    _onText!(text);
  }

  void finish(String text, [VoiceError? error]) {
    final done = _onDone!;
    _onDone = null;
    _onText = null;
    _heard = '';
    done(text, error);
  }

  @override
  void stopListening() {
    stops++;
    // 실제 브라우저처럼 멈추면 들은 데까지 끝으로 넘긴다.
    if (listening) finish(_heard);
  }

  @override
  Future<bool> speak(String text) async {
    spoken.add(text);
    return speaks;
  }

  @override
  void stopSpeaking() {}
}

/// AI 그림도 만들 수 있는 가짜 서비스. 실제 그림 서버에는 요청하지 않는다.
class FakePictureAi extends FakeAi implements PictureMaker {
  /// 1×1 PNG.
  static final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );

  /// 받은 그림 요청(다이어리 ID, 글).
  final pictureRequests = <({String diaryId, String body})>[];

  /// 있으면 이 까닭으로 실패한다.
  PictureException? failWith;

  @override
  Future<Uint8List> makePicture({
    required String sessionId,
    required String diaryId,
    required DateTime date,
    required String title,
    required String body,
    SceneSpec? scene,
  }) async {
    pictureRequests.add((diaryId: diaryId, body: body));
    if (failWith case final e?) throw e;
    return png;
  }
}
