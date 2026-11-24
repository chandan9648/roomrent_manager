import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomrent_manager/models/rental_models.dart';
import 'package:roomrent_manager/screens/home_shell.dart';

void main() {
  final tenant = Tenant(
    id: 'tenant-1',
    name: 'Test tenant',
    phone: '1234567890',
    propertyId: 'property-1',
    propertyName: 'Test property',
    roomNo: '101',
    rent: 5000,
    deposit: 1000,
    dueDay: 1,
    joinedAt: DateTime(2026, 1, 1),
  );

  final forms = <String, Future<void> Function(BuildContext)>{
    'property': showPropertyForm,
    'payment': (context) => showPaymentForm(context, [tenant], const []),
  };

  for (final entry in forms.entries) {
    testWidgets('${entry.key} form survives dismissal with the keyboard open',
        (tester) async {
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => entry.value(context),
              child: const Text('Open form'),
            ),
          ),
        ),
      ));

      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();
      final field = find.byType(TextField).first;
      await tester.enterText(field, '123');
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.pumpAndSettle();

      Navigator.of(tester.element(field)).pop();
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 100);
      await tester.pump(const Duration(milliseconds: 100));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Open form'), findsOneWidget);
    });
  }
}
