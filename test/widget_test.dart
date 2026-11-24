import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomrent_manager/screens/auth_gate.dart';

void main() {
  testWidgets('Shows setup instructions when Firebase is not configured', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AuthGate()));

    expect(find.text('Connect your Firebase project'), findsOneWidget);
    expect(find.textContaining('flutterfire configure'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Can switch between sign in and account creation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignInScreen()));

    expect(find.text('Welcome back'), findsOneWidget);
    await tester.tap(find.text('New here? Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);

    await tester.tap(find.text('Already have an account? Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
