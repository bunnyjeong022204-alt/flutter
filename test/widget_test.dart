import 'package:flutter_test/flutter_test.dart';
import 'package:night_call/app/app.dart';

void main() {
  testWidgets('디자인 시스템 화면이 뜨고 프로젝트명은 보이지 않는다', (tester) async {
    await tester.pumpWidget(const NightCallApp());
    await tester.pump();
    expect(find.text('COLOR'), findsOneWidget);
    expect(find.textContaining('Night Call'), findsNothing);
  });
}
