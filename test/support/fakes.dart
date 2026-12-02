import 'dart:async';

import 'package:night_call/features/decorate/decor_choices.dart';
import 'package:night_call/models/chat_message.dart';
import 'package:night_call/models/story.dart';
import 'package:night_call/services/ai_service.dart';
import 'package:night_call/services/sound_service.dart';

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

  final requests = <List<ChatMessage>>[];
  final sessions = <String>[];
  final _replies = <Completer<AiReply>>[];

  final pageRequests = <List<ChatMessage>>[];
  final _pages = <Completer<GeneratedPage>>[];

  final sceneRequests = <({String title, String body})>[];
  final decorRequests = <DecorChoices?>[];
  final _scenes = <Completer<GeneratedScene>>[];

  @override
  Future<bool> checkMockMode() async => mock;

  @override
  Future<AiReply> sendMessage(String sessionId, List<ChatMessage> history) {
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
