import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/rent_schedule.dart';

DateTime _date(dynamic value) => value is Timestamp
    ? value.toDate()
    : (value is DateTime ? value : DateTime.now());

class PropertyUnit {
  final String id, name, address;
  final int totalRooms;
  final bool deleted;
  final DateTime? deletedAt;
  const PropertyUnit(
      {required this.id,
      required this.name,
      required this.address,
      required this.totalRooms,
      this.deleted = false,
      this.deletedAt});
  factory PropertyUnit.fromMap(String id, Map<String, dynamic> m) =>
      PropertyUnit(
          id: id,
          name: m['name'] ?? '',
          address: m['address'] ?? '',
          totalRooms: (m['totalRooms'] ?? 0) as int,
          deleted: m['deleted'] == true,
          deletedAt: m['deletedAt'] is Timestamp
              ? (m['deletedAt'] as Timestamp).toDate()
              : null);
  Map<String, dynamic> toMap() => {
        'name': name,
        'address': address,
        'totalRooms': totalRooms,
        'deleted': false,
        'createdAt': FieldValue.serverTimestamp()
      };
}

class Tenant {
  final String id, name, phone, propertyId, propertyName, roomNo;
  final String about, joinedOn, firstDueOn, rentSchedule;
  final bool whatsappReminders;
  final int rent, deposit, dueDay;
  final DateTime joinedAt;
  final bool active;
  final bool deleted;
  final DateTime? deletedAt;
  const Tenant(
      {required this.id,
      required this.name,
      required this.phone,
      required this.propertyId,
      required this.propertyName,
      required this.roomNo,
      required this.rent,
      required this.deposit,
      required this.dueDay,
      required this.joinedAt,
      this.about = '',
      this.joinedOn = '',
      this.firstDueOn = '',
      this.rentSchedule = 'calendar',
      this.whatsappReminders = false,
      this.active = true,
      this.deleted = false,
      this.deletedAt});
  factory Tenant.fromMap(String id, Map<String, dynamic> m) => Tenant(
      id: id,
      name: m['name'] ?? '',
      phone: m['phone'] ?? '',
      propertyId: m['propertyId'] ?? '',
      propertyName: m['propertyName'] ?? '',
      roomNo: m['roomNo'] ?? '',
      rent: (m['rent'] ?? 0) as int,
      deposit: (m['deposit'] ?? 0) as int,
      dueDay: (m['dueDay'] ?? 1) as int,
      joinedAt: _date(m['joinedAt']),
      about: m['about'] ?? '',
      joinedOn: m['joinedOn'] ?? '',
      firstDueOn: m['firstDueOn'] ?? '',
      rentSchedule: m['rentSchedule'] ?? 'calendar',
      whatsappReminders: m['whatsappReminders'] == true,
      active: m['active'] ?? true,
      deleted: m['deleted'] == true,
      deletedAt: m['deletedAt'] is Timestamp
          ? (m['deletedAt'] as Timestamp).toDate()
          : null);
  Map<String, dynamic> toMap() => {
        'name': name,
        'phone': phone,
        'propertyId': propertyId,
        'propertyName': propertyName,
        'roomNo': roomNo,
        'rent': rent,
        'deposit': deposit,
        'dueDay': dueDay,
        'joinedAt': Timestamp.fromDate(joinedAt),
        'about': about,
        'joinedOn': joinedOn,
        'firstDueOn': firstDueOn,
        'rentSchedule': rentSchedule,
        'whatsappReminders': whatsappReminders,
        if (whatsappReminders)
          'whatsappConsentAt': FieldValue.serverTimestamp(),
        'active': active,
        'deleted': false,
        'createdAt': FieldValue.serverTimestamp()
      };

  DateTime get startDate =>
      parseDateKey(joinedOn) ??
      DateTime(joinedAt.year, joinedAt.month, joinedAt.day);
  DateTime get firstDueDate =>
      parseDateKey(firstDueOn) ?? firstRentDue(startDate);
  DateTime dueDateInMonth(DateTime month) => rentSchedule == 'anniversary'
      ? anniversaryInMonth(startDate, month)
      : DateTime(month.year, month.month,
          dueDay.clamp(1, DateTime(month.year, month.month + 1, 0).day));
  bool billedInMonth(DateTime month) =>
      !DateTime(month.year, month.month).isBefore(rentSchedule == 'anniversary'
          ? DateTime(firstDueDate.year, firstDueDate.month)
          : DateTime(startDate.year, startDate.month));
  DateTime get nextDueDate {
    final now = DateTime.now();
    if (rentSchedule == 'anniversary' && firstDueDate.isAfter(now)) {
      return firstDueDate;
    }
    final current = dueDateInMonth(now);
    final today = DateTime(now.year, now.month, now.day);
    return current.isBefore(today)
        ? dueDateInMonth(DateTime(now.year, now.month + 1))
        : current;
  }
}

class RentPayment {
  final String id,
      tenantId,
      tenantName,
      propertyName,
      roomNo,
      month,
      method,
      note;
  final int amount;
  final DateTime paidAt;
  final bool deleted;
  final DateTime? deletedAt;
  const RentPayment(
      {required this.id,
      required this.tenantId,
      required this.tenantName,
      required this.propertyName,
      required this.roomNo,
      required this.month,
      required this.amount,
      required this.method,
      required this.note,
      required this.paidAt,
      this.deleted = false,
      this.deletedAt});
  factory RentPayment.fromMap(String id, Map<String, dynamic> m) => RentPayment(
      id: id,
      tenantId: m['tenantId'] ?? '',
      tenantName: m['tenantName'] ?? '',
      propertyName: m['propertyName'] ?? '',
      roomNo: m['roomNo'] ?? '',
      month: m['month'] ?? '',
      amount: (m['amount'] ?? 0) as int,
      method: m['method'] ?? 'Cash',
      note: m['note'] ?? '',
      paidAt: _date(m['paidAt']),
      deleted: m['deleted'] == true,
      deletedAt: m['deletedAt'] is Timestamp
          ? (m['deletedAt'] as Timestamp).toDate()
          : null);
  Map<String, dynamic> toMap() => {
        'tenantId': tenantId,
        'tenantName': tenantName,
        'propertyName': propertyName,
        'roomNo': roomNo,
        'month': month,
        'amount': amount,
        'method': method,
        'note': note,
        'paidAt': FieldValue.serverTimestamp(),
        'deleted': false,
        'createdAt': FieldValue.serverTimestamp()
      };
}

String monthKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}';
String rentMonthLabel(String key) {
  if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(key)) return 'Unknown month';
  final parts = key.split('-');
  return monthLabel(DateTime(int.parse(parts[0]), int.parse(parts[1])));
}

String monthLabel(DateTime d) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  return '${months[d.month - 1]} ${d.year}';
}
