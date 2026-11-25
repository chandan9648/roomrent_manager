import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomrent_manager/widgets/delete_record_button.dart';

Widget action(String label,
        {required Future<void> Function() onDelete,
        required Future<void> Function() onRestore}) =>
    MaterialApp(
        home: Scaffold(
            body: DeleteRecordButton(
                label: label,
                name: 'Test record',
                warning: 'Payment history will stay.',
                onDelete: onDelete,
                onRestore: onRestore)));

void main() {
  for (final label in ['Property', 'Tenant', 'Payment']) {
    testWidgets(
        '$label deletion requires explicit confirmation and supports cancellation',
        (tester) async {
      var deletes = 0;
      await tester.pumpWidget(action(label, onDelete: () async {
        deletes++;
      }, onRestore: () async {}));
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      expect(find.text('Delete ${label.toLowerCase()}?'), findsOneWidget);
      expect(find.text('Test record'), findsOneWidget);
      expect(find.text('Payment history will stay.'), findsOneWidget);
      expect(deletes, 0);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(deletes, 0);
      expect(find.byType(AlertDialog), findsNothing);
    });
  }

  testWidgets(
      'Pending deletion blocks repeat taps and back; Undo restores the record',
      (tester) async {
    final pending = Completer<void>();
    var deletes = 0, restores = 0;
    await tester.pumpWidget(action('Payment', onDelete: () {
      deletes++;
      return pending.future;
    }, onRestore: () async {
      restores++;
    }));
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.tap(find.text('Deleting…'));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(deletes, 1);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Cancel'))
            .onPressed,
        isNull);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Payment moved to Trash.'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(restores, 1);
    expect(find.text('Payment restored.'), findsOneWidget);
  });

  testWidgets('Deletion failure keeps the warning open and lets the user retry',
      (tester) async {
    var attempts = 0;
    await tester.pumpWidget(action('Tenant', onDelete: () async {
      attempts++;
      if (attempts == 1) {
        throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'unavailable',
            message: 'private diagnostics');
      }
    }, onRestore: () async {}));
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
        find.textContaining('Check your internet connection'), findsOneWidget);
    expect(find.textContaining('private diagnostics'), findsNothing);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('Tenant moved to Trash.'), findsOneWidget);
  });

  testWidgets('Undo still works when the live list removes the deleted row',
      (tester) async {
    final pending = Completer<void>();
    var visible = true, restores = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatefulBuilder(
      builder: (context, setState) => visible
          ? DeleteRecordButton(
              label: 'Property',
              name: 'Test house',
              warning: 'Existing tenants will stay.',
              onDelete: () {
                setState(() => visible = false);
                return pending.future;
              },
              onRestore: () async {
                restores++;
                setState(() => visible = true);
              })
          : const Text('No records'),
    ))));
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    expect(find.byType(DeleteRecordButton), findsNothing);
    pending.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(restores, 1);
    expect(find.byType(DeleteRecordButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
