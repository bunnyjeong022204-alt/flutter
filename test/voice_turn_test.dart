import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/features/call/voice_turn.dart';

void main() {
  test('문장부호로 문장을 센다', () {
    expect(VoiceTurn.sentences(''), 0);
    expect(VoiceTurn.sentences('좋았어. 정말? 응!'), 3);
    expect(VoiceTurn.sentences('...'), 0);
  });

  test('문장부호 없는 받아쓰기는 한국어 문장 끝말로 센다', () {
    expect(VoiceTurn.sentences('비가 왔다 우산을 잃어버렸어요'), 2);
    expect(VoiceTurn.sentences('비가 왔다 우산을 잃어버렸어요 그래도'), 2);
    expect(VoiceTurn.enough('비가 왔다 우산을 잃어버렸어요 괜찮았죠'), isTrue);
    expect(VoiceTurn.enough('오늘은 카페에서 친구를 만나서'), isFalse);
  });
}
