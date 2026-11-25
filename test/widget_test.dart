import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomrent_manager/screens/auth_gate.dart';

void main() {
  testWidgets('Shows a safe service message when Firebase is not configured', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AuthGate()));

    expect(find.text('Service unavailable'), findsOneWidget);
    expect(find.textContaining('flutterfire configure'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Can switch between sign in and account creation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignInScreen()));

    expect(find.text('Welcome back'), findsOneWidget);
    await tester.ensureVisible(find.text('New here? Create account'));
    await tester.tap(find.text('New here? Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);

    await tester.ensureVisible(find.text('Already have an account? Sign in'));
    await tester.tap(find.text('Already have an account? Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
