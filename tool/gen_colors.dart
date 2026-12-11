// docs/design_tokens.json 의 색으로 lib/app/theme/colors.dart 를 만든다.
// 실행: dart run tool/gen_colors.dart
// 색의 기준은 JSON 이다(2026-12-11 사용자 결정). colors.dart 를 손으로 고치지 말고
// JSON 을 고친 뒤 이 스크립트를 다시 돌린다. 두 파일이 다르면 test/design_tokens_test.dart 가 실패한다.
import 'dart:convert';
import 'dart:io';

const tokensPath = 'docs/design_tokens.json';
const colorsPath = 'lib/app/theme/colors.dart';

/// JSON 글을 읽어 colors.dart 의 내용을 돌려준다. 테스트도 이 함수를 쓴다.
String colorsDartFrom(String tokensJson) {
  final tokens = jsonDecode(tokensJson) as Map<String, dynamic>;
  final colors = tokens['color'] as Map<String, dynamic>;
  final notes = (tokens[r'$color-notes'] as Map<String, dynamic>?) ?? const {};
  final out = StringBuffer()
    ..writeln(
      '// 이 파일은 tool/gen_colors.dart 가 docs/design_tokens.json 으로 만든다. 직접 고치지 마세요.',
    )
    ..writeln('// 색을 바꾸려면 JSON 을 고친 뒤 `dart run tool/gen_colors.dart` 를 실행해요.')
    ..writeln("import 'package:material_ui/material_ui.dart';")
    ..writeln()
    ..writeln('/// 색상 토큰. 기준은 docs/design_tokens.json 의 `color`.')
    ..writeln('abstract final class NCColors {');
  var first = true;
  for (final MapEntry(:key, :value) in colors.entries) {
    final hex = value as String;
    if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) {
      throw FormatException('색 값은 #RRGGBB 여야 해요: $key = $hex');
    }
    if (!first) out.writeln();
    first = false;
    final note = notes[key];
    if (note is String && note.isNotEmpty) out.writeln('  /// $note');
    out.writeln(
      '  static const ${_camel(key)} = Color(0xFF${hex.substring(1).toUpperCase()});',
    );
  }
  out.writeln('}');
  return out.toString();
}

/// paper-mint → paperMint
String _camel(String key) {
  final parts = key.split('-');
  return parts.first +
      parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
}

void main() {
  final generated = colorsDartFrom(File(tokensPath).readAsStringSync());
  File(colorsPath).writeAsStringSync(generated);
  stdout.writeln('$colorsPath 를 $tokensPath 로 다시 만들었어요.');
}
