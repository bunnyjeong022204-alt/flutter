import 'dart:math';

import '../models/chat_message.dart';
import '../models/story.dart';

/// 지금 대화와 관련 있어 보여, 대화 상대(로컬 AI)에게 문맥으로 건네는 지난 기록 한 개.
class MemorySnippet {
  const MemorySnippet({
    required this.date,
    required this.title,
    required this.text,
  });

  final DateTime date;
  final String title;
  final String text;

  Map<String, String> toJson() => {
    'date': dateKey(date),
    'title': title,
    'text': text,
  };
}

/// 이 브라우저에 저장된 기록 가운데 지금 대화와 관련 있는 것을 고른다.
///
/// 모든 계산은 이 기기에서 한다. 벡터 DB나 외부 서비스 없이, 최근 사용자 말에서 뽑은
/// 낱말(조사를 뗀 명사 위주)이 기록의 제목·글·원문에 얼마나 나오는지로 점수를 매긴다.
/// 여러 기록에 흔한 낱말은 덜 친다. 관련 있는 기록이 없으면 빈 목록이다.
class MemoryRecall {
  const MemoryRecall._();

  /// 한 번에 건네는 기록 수와 기록당 글자 수. backend/app.py 의 제한보다 작다.
  static const limit = 3;
  static const maxText = 300;
  static const maxTitle = 40;

  /// 대화에서 살펴볼 최근 사용자 말의 수.
  static const recentTurns = 4;

  static List<MemorySnippet> find(
    Iterable<DailyRecord> records,
    List<ChatMessage> conversation,
  ) {
    final said = [
      for (final m in conversation)
        if (m.role == ChatRole.user) m.text,
    ];
    if (said.isEmpty || records.isEmpty) return const [];
    final query = terms(said.skip(max(0, said.length - recentTurns)).join(' '));
    if (query.isEmpty) return const [];

    final docs = [
      for (final r in records)
        (
          record: r,
          terms: terms('${r.page.title} ${r.page.body} ${r.originalText}'),
        ),
    ];
    // 여러 기록에 두루 나오는 낱말일수록 가볍게 친다.
    double weight(String term) {
      final df = docs.where((d) => _contains(d.terms, term)).length;
      return log(1 + docs.length / max(1, df));
    }

    final scored = <({DailyRecord record, double score})>[];
    for (final d in docs) {
      var score = 0.0;
      for (final term in query) {
        if (_contains(d.terms, term)) score += weight(term);
      }
      if (score > 0) scored.add((record: d.record, score: score));
    }
    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : b.record.date.compareTo(a.record.date);
    });
    return [
      for (final s in scored.take(limit))
        MemorySnippet(
          date: s.record.date,
          title: _cut(s.record.page.title, maxTitle),
          text: _cut(
            s.record.page.body.trim().isNotEmpty
                ? s.record.page.body
                : s.record.originalText,
            maxText,
          ),
        ),
    ];
  }

  /// 낱말이 같거나, 두 글자 이상이 앞에서부터 겹치면(면접 ↔ 면접날) 같은 것으로 본다.
  static bool _contains(Set<String> doc, String term) {
    if (doc.contains(term)) return true;
    for (final w in doc) {
      if (w.length >= 2 && term.length >= 2) {
        if (w.startsWith(term) || term.startsWith(w)) return true;
      }
    }
    return false;
  }

  static String _cut(String text, int n) {
    final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return flat.length <= n ? flat : '${flat.substring(0, n)}…';
  }

  // 뒤에서부터 떼어 낼 조사. 긴 것을 먼저 본다.
  static const _particles = [
    '에서는',
    '에게서',
    '한테서',
    '이랑은',
    '으로는',
    '까지',
    '부터',
    '에서',
    '에게',
    '한테',
    '이랑',
    '하고',
    '으로',
    '처럼',
    '보다',
    '은',
    '는',
    '이',
    '가',
    '을',
    '를',
    '에',
    '랑',
    '와',
    '과',
    '도',
    '만',
    '의',
    '로',
  ];

  // 어느 대화에나 나오는 말. 관련성을 만들지 않는다.
  static const _stop = {
    '오늘',
    '어제',
    '내일',
    '그냥',
    '정말',
    '진짜',
    '너무',
    '조금',
    '많이',
    '그리고',
    '그래서',
    '그런데',
    '근데',
    '하지만',
    '그때',
    '이제',
    '아직',
    '나',
    '저',
    '제가',
    '내가',
    '우리',
    '저희',
    '같이',
    '함께',
    '다시',
    '계속',
    '하루',
    '느낌',
    '기분',
    '생각',
    '이야기',
    '얘기',
    '여보세요',
    '때문',
  };

  // 서술어로 보이는 끝. '바다', '강아지', '어머니' 같은 명사는 남도록 좁게 잡는다.
  static final _predicate = RegExp(
    r'(요|.{2}다|었어|았어|했어|였어|갔어|왔어|봤어|는데|은데|어서|아서|해서|니까|지만|는지|려고|면서|거든|었고|았고|했고|같아|싶어)$',
  );

  /// 말에서 비교할 낱말을 뽑는다. 서술어(…요, …다)는 대부분 버리고 명사 쪽을 남긴다.
  static Set<String> terms(String text) {
    final out = <String>{};
    for (var w in text.split(RegExp(r'[^0-9A-Za-z가-힣]+'))) {
      if (w.isEmpty) continue;
      w = w.toLowerCase();
      if (_predicate.hasMatch(w)) continue;
      for (final p in _particles) {
        if (w.length > p.length + 1 && w.endsWith(p)) {
          w = w.substring(0, w.length - p.length);
          break;
        }
      }
      if (w.length < 2 || _stop.contains(w)) continue;
      out.add(w);
    }
    return out;
  }
}
