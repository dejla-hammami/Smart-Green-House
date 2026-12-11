// Smoke test de l'écran de connexion.

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_greenhouse/main.dart';

void main() {
  testWidgets('Sign in screen is displayed on startup', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SmartGreenhouseApp());

    expect(find.text('Smart Greenhouse'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('Sign up screen can be opened from sign in', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SmartGreenhouseApp());

    await tester.ensureVisible(find.text('Sign Up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsWidgets);
  });
}
