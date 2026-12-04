import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/models/chat_message.dart';
import 'package:night_call/services/memory_recall.dart';

import 'support/fakes.dart';

void main() {
  List<ChatMessage> talk(List<String> said) => [
    const ChatMessage(ChatRole.assistant, '여보세요? 오늘 하루는 어떠셨어요?'),
    for (final s in said) ChatMessage(ChatRole.user, s),
  ];

  final interview = record(
    date: DateTime(2026, 12, 2),
    title: '면접 준비',
    body: '내일 오전에 카페 알바 면접이 있어서 떨렸다.',
  );
  final sea = record(
    date: DateTime(2026, 11, 20),
    title: '바다 산책',
    body: '동생과 바다를 걸으며 강아지를 봤다.',
  );
  final school = record(
    date: DateTime(2026, 11, 25),
    title: '도서관',
    body: '학교 도서관에서 시험 공부를 했다.',
  );

  test('조사를 떼고 같은 낱말이 나온 기록을 고른다', () {
    final found = MemoryRecall.find([
      sea,
      interview,
      school,
    ], talk(['오늘 면접을 보고 왔어요']));
    expect(found.map((m) => m.title), ['면접 준비']);
    expect(found.single.toJson(), {
      'date': '2026-12-02',
      'title': '면접 준비',
      'text': '내일 오전에 카페 알바 면접이 있어서 떨렸다.',
    });
  });

  test('명사 끝이 서술어처럼 보여도 남긴다 (바다, 강아지)', () {
    expect(MemoryRecall.terms('바다에서 강아지랑 놀았어요'), {'바다', '강아지'});
    expect(
      MemoryRecall.find([interview, sea], talk(['강아지가 귀여웠어요'])).single.title,
      '바다 산책',
    );
  });

  test('관련 없는 말, 흔한 말, 빈 대화에는 기록을 건네지 않는다', () {
    expect(MemoryRecall.find([interview, sea], talk(['그냥 피곤했어요'])), isEmpty);
    expect(
      MemoryRecall.find([interview, sea], talk(['오늘 정말 너무 좋았어요'])),
      isEmpty,
    );
    expect(MemoryRecall.find([interview, sea], talk([])), isEmpty);
    expect(MemoryRecall.find([], talk(['면접 봤어요'])), isEmpty);
  });

  test('최대 세 개, 점수가 같으면 최근 기록 먼저, 글은 짧게 자른다', () {
    final many = [
      for (var d = 1; d <= 5; d++)
        record(
          date: DateTime(2026, 11, d),
          title: '카페 $d',
          body: '카페에서 ${'오래 ' * 200}앉아 있었다.',
        ),
    ];
    final found = MemoryRecall.find(many, talk(['카페에 갔어요']));
    expect(found, hasLength(MemoryRecall.limit));
    expect(found.first.date, DateTime(2026, 11, 5));
    expect(found.first.text.length, MemoryRecall.maxText + 1);
    expect(found.first.text, endsWith('…'));
  });

  test('최근 사용자 말 네 개만 본다', () {
    final found = MemoryRecall.find([
      interview,
    ], talk(['면접 얘기', '하나', '둘', '셋', '넷']));
    expect(found, isEmpty);
  });
}
