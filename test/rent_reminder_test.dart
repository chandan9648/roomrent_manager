import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomrent_manager/models/rental_models.dart';
import 'package:roomrent_manager/models/rent_summary.dart';
import 'package:roomrent_manager/utils/rent_reminder.dart';
import 'package:roomrent_manager/utils/rent_schedule.dart';
import 'package:roomrent_manager/widgets/tenant_form_sheet.dart';

Tenant newTenant({bool reminders = true}) => Tenant(
    id: 't1',
    name: 'Amit',
    phone: '+919876543210',
    about: 'Teacher',
    propertyId: 'p1',
    propertyName: 'Green House',
    roomNo: '101',
    rent: 5000,
    deposit: 0,
    dueDay: 10,
    joinedAt: DateTime.utc(2026, 11, 10),
    joinedOn: '2026-11-10',
    firstDueOn: '2026-12-10',
    rentSchedule: 'anniversary',
    whatsappReminders: reminders);

void main() {
  test('Anniversary dates handle month ends, leap years and year rollover', () {
    expect(dateKey(firstRentDue(DateTime(2026, 11, 10))), '2026-12-10');
    expect(dateKey(firstRentDue(DateTime(2026, 1, 31))), '2026-02-28');
    expect(dateKey(firstRentDue(DateTime(2028, 1, 31))), '2028-02-29');
    expect(
        dateKey(anniversaryInMonth(DateTime(2026, 1, 31), DateTime(2026, 3))),
        '2026-03-31');
    expect(dateKey(firstRentDue(DateTime(2026, 12, 31))), '2027-01-31');
    expect(parseDateKey('2026-02-31'), isNull);
  });
  test('Move-in month is not charged for new anniversary tenants', () {
    final tenant = newTenant();
    expect(RentSummary([tenant], [], DateTime(2026, 11)).expected, 0);
    expect(RentSummary([tenant], [], DateTime(2026, 12)).expected, 5000);
    expect(tenant.dueDateInMonth(DateTime(2027, 1)), DateTime(2027, 1, 10));
  });
  test(
      'WhatsApp reminder includes outstanding rent and a correctly encoded phone link',
      () {
    final tenant = newTenant();
    final payment = RentPayment(
        id: 'p',
        tenantId: 't1',
        tenantName: tenant.name,
        propertyName: tenant.propertyName,
        roomNo: '101',
        month: '2026-12',
        amount: 1500,
        method: 'Cash',
        note: '',
        paidAt: DateTime(2026, 12, 10));
    final reminder = RentReminder(tenant, [payment], DateTime(2026, 12, 10));
    expect(reminder.outstanding, 3500);
    expect(reminder.message, contains('₹3,500'));
    expect(reminder.message, contains('10/12/2026'));
    expect(reminder.message, isNot(contains('Teacher')));
    expect(reminder.whatsappUri!.path, '/919876543210');
    expect(reminder.whatsappUri!.queryParameters['text'], reminder.message);
    expect(RentReminder(tenant, [], DateTime(2026, 11, 10)).dueDate,
        DateTime(2026, 12, 10));
  });
  test(
      'Mobile numbers are normalized without guessing international country codes',
      () {
    expect(normalizeWhatsAppPhone('98765 43210'), '+919876543210');
    expect(normalizeWhatsAppPhone('+44 7700 900123'), '+447700900123');
    expect(normalizeWhatsAppPhone('91 98765 43210'), '+919876543210');
    expect(normalizeWhatsAppPhone('1234567'), isNull);
    expect(normalizeWhatsAppPhone('javascript:alert(1)'), isNull);
  });
  testWidgets('Tenant name, mobile, About and move-in date are compulsory',
      (tester) async {
    var saves = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: TenantFormSheet(
      properties: const [
        PropertyUnit(id: 'p1', name: 'House', address: 'Road', totalRooms: 1)
      ],
      onSave: (_) async {
        saves++;
      },
    ))));
    await tester.ensureVisible(find.text('Save tenant'));
    await tester.tap(find.text('Save tenant'));
    await tester.pumpAndSettle();
    expect(saves, 0);
    expect(find.text('Choose the date the room was given.'), findsOneWidget);
    expect(find.text('Enter 10 Indian digits or a number with +country code.'),
        findsOneWidget);
    expect(find.text('This field is required.'), findsNWidgets(3));
  });
  testWidgets(
      'Move-in picker shows the following month date and saving preserves it',
      (tester) async {
    Tenant? saved;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: TenantFormSheet(
      properties: const [
        PropertyUnit(id: 'p1', name: 'House', address: 'Road', totalRooms: 1)
      ],
      onSave: (tenant) async {
        saved = tenant;
      },
    ))));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Amit');
    await tester.enterText(fields.at(1), '9876543210');
    await tester.enterText(fields.at(2), 'Teacher');
    await tester.ensureVisible(fields.at(3));
    await tester.tap(fields.at(3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('First rent due:'), findsOneWidget);
    await tester.enterText(fields.at(4), '101');
    await tester.enterText(fields.at(5), '5000');
    await tester.ensureVisible(find.text('Save tenant'));
    await tester.tap(find.text('Save tenant'));
    await tester.pumpAndSettle();
    expect(saved, isNotNull);
    expect(saved!.phone, '+919876543210');
    expect(saved!.about, 'Teacher');
    expect(saved!.firstDueOn, dateKey(firstRentDue(saved!.startDate)));
    expect(saved!.whatsappReminders, isFalse);
  });
}
