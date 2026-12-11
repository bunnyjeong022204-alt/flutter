import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/gen_colors.dart' as gen;

void main() {
  test('colors.dart 는 design_tokens.json 으로 만든 내용과 같다', () {
    final expected = gen.colorsDartFrom(
      File(gen.tokensPath).readAsStringSync(),
    );
    final actual = File(gen.colorsPath).readAsStringSync();
    expect(
      actual.replaceAll('\r\n', '\n'),
      expected,
      reason:
          '색의 기준은 docs/design_tokens.json 이에요. JSON 을 고쳤다면 '
          '`dart run tool/gen_colors.dart` 를 실행해 colors.dart 를 다시 만들어 주세요.',
    );
  });

  test('잘못된 색 값은 만들지 않는다', () {
    expect(
      () => gen.colorsDartFrom('{"color": {"bad": "red"}}'),
      throwsFormatException,
    );
  });
}
