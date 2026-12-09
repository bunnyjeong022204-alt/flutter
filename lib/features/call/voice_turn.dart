/// 말로 하는 한 번의 차례를 언제 끝낼지 정한다.
///
/// 말이 [maxSentences] 문장 이상이 되거나, 말이 시작된 뒤 [silence] 동안 새 말이 없으면
/// 받아쓰기를 멈추고 들은 말을 바로 보낸다.
class VoiceTurn {
  static const maxSentences = 3;
  static const silence = Duration(seconds: 3);

  /// 문장 끝: 마침표·물음표·느낌표, 또는 받아쓰기가 문장부호 없이 넘긴
  /// 한국어 문장 끝말(다·요·죠·까) 뒤의 띄어쓰기나 글 끝.
  static final _end = RegExp(r'[.!?。]+|(?<=[다요죠까])(?=\s|$)');

  /// [text] 에 든 문장 수를 어림한다. 문장부호가 없는 받아쓰기 글도 센다.
  static int sentences(String text) {
    final t = text.trim();
    if (t.isEmpty) return 0;
    var count = 0;
    var start = 0;
    for (final m in _end.allMatches(t)) {
      if (t
          .substring(start, m.end)
          .replaceAll(RegExp(r'[.!?。\s]'), '')
          .isNotEmpty) {
        count++;
      }
      start = m.end;
    }
    // 끝말 없이 이어지는 마지막 말은 아직 끝나지 않은 문장이라 세지 않는다.
    return count;
  }

  /// 지금까지 들은 글로 받아쓰기를 끝낼지.
  static bool enough(String text) => sentences(text) >= maxSentences;
}
