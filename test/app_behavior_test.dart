import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:roomrent_manager/main.dart';
import 'package:roomrent_manager/screens/auth_gate.dart';
import 'package:roomrent_manager/screens/home_shell.dart';
import 'package:roomrent_manager/widgets/app_exit_scope.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Sun and moon switch themes and remember the selection',
      (tester) async {
    await tester.pumpWidget(const RoomRentApp(home: SignInScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to dark mode'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark);
    expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('appearance'),
        'dark');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const RoomRentApp(home: SignInScreen()));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark);
    await tester.tap(find.byTooltip('Switch to light mode'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android back shows a warning and exits only after confirmation',
      (tester) async {
    var exits = 0;
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exits++;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(const MaterialApp(
        home: AppExitScope(child: Scaffold(body: Text('Home')))));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Exit RoomRent Manager?'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(exits, 0);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit app'));
    await tester.pumpAndSettle();
    expect(exits, 1);
  });

  testWidgets(
      'Invalid property details are rejected before contacting Firebase',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                      onPressed: () => showPropertyForm(context),
                      child: const Text('Open'),
                    )))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test house');
    await tester.enterText(fields.at(1), 'Main road');
    await tester.enterText(fields.at(2), '-2');
    await tester.ensureVisible(find.text('Save property'));
    await tester.tap(find.text('Save property'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a whole number from 1 to 10000.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Close form'));
    await tester.pumpAndSettle();
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Test house'), findsOneWidget);
    await tester.tap(find.byTooltip('Close form'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Add property'), findsNothing);
  });

  testWidgets('Empty credentials do not start authentication', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignInScreen()));
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
