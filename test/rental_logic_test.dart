import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomrent_manager/models/rental_models.dart';
import 'package:roomrent_manager/models/rent_summary.dart';
import 'package:roomrent_manager/utils/user_message.dart';
import 'package:roomrent_manager/utils/validation.dart';

Tenant tenant(String id, {bool active = true, bool deleted = false}) => Tenant(
    id: id,
    name: id,
    phone: '9876543210',
    propertyId: 'p1',
    propertyName: 'House',
    roomNo: id,
    rent: 5000,
    deposit: 0,
    dueDay: 1,
    joinedAt: DateTime(2026, 1),
    active: active,
    deleted: deleted);
RentPayment payment(String id, int amount,
        {String month = '2026-11', bool deleted = false}) =>
    RentPayment(
        id: id,
        tenantId: id,
        tenantName: id,
        propertyName: 'House',
        roomNo: id,
        month: month,
        amount: amount,
        method: 'Cash',
        note: '',
        paidAt: DateTime(2026, 11, 25),
        deleted: deleted);

void main() {
  test(
      'Deleted payments leave collection totals and restore the pending balance',
      () {
    final deleted = RentSummary(
        [tenant('a')], [payment('a', 5000, deleted: true)], DateTime(2026, 11));
    expect(deleted.collected, 0);
    expect(deleted.pending, 5000);
    final restored =
        RentSummary([tenant('a')], [payment('a', 5000)], DateTime(2026, 11));
    expect(restored.collected, 5000);
    expect(restored.pending, 0);
  });
  test(
      'Deleting a tenant removes expected rent while preserving their payment history',
      () {
    final summary = RentSummary([tenant('a', deleted: true), tenant('b')],
        [payment('a', 2000)], DateTime(2026, 11));
    expect(summary.expected, 5000);
    expect(summary.collected, 2000);
    expect(summary.pending, 5000);
  });
  test(
      'Legacy records default to visible and deletion metadata survives parsing',
      () {
    expect(
        PropertyUnit.fromMap('p', {'name': 'House', 'totalRooms': 1}).deleted,
        isFalse);
    expect(Tenant.fromMap('t', {'name': 'Tenant'}).deleted, isFalse);
    expect(RentPayment.fromMap('pay', {'amount': 100}).deleted, isFalse);
    expect(PropertyUnit.fromMap('p', {'deleted': true}).deleted, isTrue);
    expect(Tenant.fromMap('t', {'deleted': true}).deleted, isTrue);
    expect(RentPayment.fromMap('pay', {'deleted': true}).deleted, isTrue);
  });
  test('Overpayments and archived tenants cannot hide another tenant balance',
      () {
    final summary = RentSummary(
        [tenant('a'), tenant('b'), tenant('old', active: false)],
        [payment('a', 10000), payment('old', 5000)],
        DateTime(2026, 11));
    expect(summary.expected, 10000);
    expect(summary.collected, 15000);
    expect(summary.pending, 5000);
    expect(summary.collectionPercent, 50);
  });
  test('Only the selected month counts and partial payments reduce balances',
      () {
    final summary = RentSummary(
        [tenant('a')],
        [payment('a', 1500), payment('a', 5000, month: '2026-10')],
        DateTime(2026, 11));
    expect(summary.pending, 3500);
    expect(summary.collected, 1500);
  });
  test('Malformed legacy payment months cannot crash history', () {
    for (final month in ['', 'oops', '2026-00', '2026-13', '26-11']) {
      expect(rentMonthLabel(month), 'Unknown month');
    }
    expect(rentMonthLabel('2026-11'), 'Nov 2026');
  });
  test('Validation rejects invalid amounts, phone numbers and blank data', () {
    for (final amount in ['0', '-1', '1.5', '100000001', 'abc']) {
      expect(InputValidation.integer(amount), isNotNull);
    }
    expect(InputValidation.integer('5000'), isNull);
    expect(InputValidation.phone('+91 98765 43210'), isNull);
    expect(InputValidation.phone('123----'), isNotNull);
    expect(InputValidation.requiredText('   '), isNotNull);
  });
  test('User errors do not expose backend exception details', () {
    expect(
        userMessage(FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
            message: 'internal sensitive path')),
        isNot(contains('internal sensitive path')));
    expect(userMessage(Exception('sensitive token')),
        isNot(contains('sensitive token')));
  });
}
