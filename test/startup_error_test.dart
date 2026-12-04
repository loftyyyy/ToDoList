import 'package:flutter_test/flutter_test.dart';
import 'package:todolist/main.dart';

void main() {
  testWidgets('startup failure shows a retry action', (tester) async {
    await tester.pumpWidget(const FirebaseStartupErrorApp());

    expect(find.text('Could not connect to Firebase'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
