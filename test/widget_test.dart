import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tutorsearch_app/main.dart';

void main() {
  testWidgets('shows the TutorUP splash screen on launch', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('TutorUP'), findsOneWidget);
    expect(find.text('Aprende, Estudia, Mejora y Comparte'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
