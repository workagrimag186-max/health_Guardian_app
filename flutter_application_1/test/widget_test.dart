// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// IMPORTANT: Assuming your main widget is named 'HealthGuardianApp'
// (If not, please replace HealthGuardianApp below with the actual widget name
// defined in your main.dart file).
import 'package:flutter_application_1/lib/main.dart'; // Corrected import path

void main() {
  testWidgets('App loads initial screen', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const HealthGuardianApp()); // Assumes your main widget is called HealthGuardianApp

    // You can add a basic check here, for example, checking if a title exists.
    expect(find.byType(MaterialApp), findsOneWidget);

    // Example: Check if a key phrase from the app bar title is present
    expect(find.textContaining('Wellness'), findsOneWidget);
  });
}
