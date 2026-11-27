// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:bible_ai/core/firebase_setup_error_screen.dart';

void main() {
  testWidgets('shows Firebase setup guidance', (WidgetTester tester) async {
    await tester.pumpWidget(
      FirebaseSetupErrorScreen(
        error: StateError('Firebase options are missing'),
        onRetry: () {},
      ),
    );

    expect(find.text('Firebase setup needed'), findsOneWidget);
  });
}
