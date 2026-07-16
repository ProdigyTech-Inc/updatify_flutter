// Smoke test for the example app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:example/main.dart';

void main() {
  testWidgets('renders the app scaffold with the release notes button',
      (WidgetTester tester) async {
    await tester.pumpWidget(const App());
    await tester.pump();

    expect(find.text('Updatify'), findsOneWidget);
    expect(
      find.widgetWithText(ElevatedButton, 'Show release notes'),
      findsOneWidget,
    );
  });
}
