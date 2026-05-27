import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presence_link/shared/widgets/custom_button.dart';

void main() {
  testWidgets('CustomButton renders text and triggers callback', (WidgetTester tester) async {
    bool pressed = false;

    // Build the widget tree with CustomButton inside a MaterialApp
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomButton(
            text: 'Test Button',
            onPressed: () {
              pressed = true;
            },
          ),
        ),
      ),
    );

    // Verify button text is displayed
    expect(find.text('Test Button'), findsOneWidget);

    // Tap the button
    await tester.tap(find.text('Test Button'));
    await tester.pumpAndSettle();

    // Verify callback was triggered
    expect(pressed, isTrue);
  });
}
