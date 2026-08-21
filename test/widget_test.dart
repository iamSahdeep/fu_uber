import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fu_uber/app.dart';

void main() {
  testWidgets('Ocity App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SaamayaApp());

    // Basic assertion that SaamayaApp exists and can be pumped
    expect(find.byType(SaamayaApp), findsOneWidget);

    // Consume splash screen session restore timer
    await tester.pump(const Duration(seconds: 3));
  });
}
