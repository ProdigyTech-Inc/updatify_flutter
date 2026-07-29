// Smoke test for the example app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:example/main.dart';

void main() {
  testWidgets('renders the app scaffold with the presentation actions',
      (WidgetTester tester) async {
    await tester.pumpWidget(const App());
    await tester.pump();

    expect(find.text('Updatify Flutter'), findsOneWidget);
    expect(find.text('Modal dialog'), findsOneWidget);
    expect(find.text('Bottom sheet'), findsOneWidget);
    expect(find.text('Custom vote control'), findsOneWidget);
  });
}
