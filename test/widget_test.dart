import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracker/presentation/widgets/empty_state_widget.dart';

void main() {
  testWidgets('EmptyStateWidget renders title and message', (WidgetTester tester) async {
    // Build our widget in a MaterialApp wrapper since it uses Scaffold/Text
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyStateWidget(
            title: 'No Expenses Yet',
            message: 'Tap the + button to add your first expense',
            icon: Icons.attach_money,
          ),
        ),
      ),
    );

    // Verify that our EmptyStateWidget shows the correct title and message.
    expect(find.text('No Expenses Yet'), findsOneWidget);
    expect(find.text('Tap the + button to add your first expense'), findsOneWidget);
    expect(find.byIcon(Icons.attach_money), findsOneWidget);
  });
}
