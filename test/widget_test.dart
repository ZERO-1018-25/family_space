import 'package:flutter_test/flutter_test.dart';
import 'package:family_space/main.dart';

void main() {
  testWidgets('앱이 실행된다', (WidgetTester tester) async {
    await tester.pumpWidget(const FamilySpaceApp());
    expect(find.text('우리 가족 Space'), findsOneWidget);
  });
}