import 'package:flutter_test/flutter_test.dart';
import 'package:workshop_student_assistant/main.dart';

void main() {
  testWidgets('Student Assistant app loads',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StudentAssistantApp());

    expect(find.byType(StudentAssistantApp), findsOneWidget);
  });
}