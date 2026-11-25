import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/rental_models.dart';
import '../models/record_type.dart';
import '../utils/validation.dart';
import '../utils/rent_schedule.dart';

class FirestoreService {
  FirestoreService._();
  static final instance = FirestoreService._();
  final _db = FirebaseFirestore.instance;
  String get uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Please sign in again to continue.');
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _col(String name) =>
      _db.collection('users').doc(uid).collection(name);

  Stream<List<PropertyUnit>> properties({bool includeDeleted = false}) =>
      _col('properties').orderBy('createdAt', descending: true).snapshots().map(
          (s) => s.docs
              .map((d) => PropertyUnit.fromMap(d.id, d.data()))
              .where((p) => includeDeleted || !p.deleted)
              .toList());
  Stream<List<Tenant>> tenants(
          {bool activeOnly = true, bool includeDeleted = false}) =>
      _col('tenants').snapshots().map((s) => s.docs
          .map((d) => Tenant.fromMap(d.id, d.data()))
          .where((t) =>
              (includeDeleted || !t.deleted) && (!activeOnly || t.active))
          .toList());
  Stream<List<RentPayment>> payments({bool includeDeleted = false}) =>
      _col('payments').orderBy('paidAt', descending: true).snapshots().map(
          (s) => s.docs
              .map((d) => RentPayment.fromMap(d.id, d.data()))
              .where((p) => includeDeleted || !p.deleted)
              .toList());

  Future<void> setRecordDeleted(RecordType type, String id,
      {required bool deleted, required String ownerId}) async {
    _documentId(id);
    if (uid != ownerId) {
      throw StateError(
          'Sign in to the original account to change this record.');
    }
    final ref = _db
        .collection('users')
        .doc(ownerId)
        .collection(type.collection)
        .doc(id);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw StateError('This record no longer exists.');
      if ((snapshot.data()?['deleted'] == true) == deleted) return;
      transaction.update(ref, {
        'deleted': deleted,
        'deletedAt':
            deleted ? FieldValue.serverTimestamp() : FieldValue.delete(),
      });
    });
  }

  void _validate(Iterable<String?> messages) {
    for (final message in messages) {
      if (message != null) throw ArgumentError(message);
    }
  }

  void _documentId(String id) {
    if (id.isEmpty || id.length > 128 || id.contains('/')) {
      throw ArgumentError('Invalid record. Refresh and try again.');
    }
  }

  Future<void> addProperty(PropertyUnit p) async {
    _validate([
      InputValidation.requiredText(p.name),
      InputValidation.requiredText(p.address, max: 500),
      InputValidation.integer('${p.totalRooms}', max: 10000),
    ]);
    await _col('properties').add(p.toMap());
  }

  Future<void> addTenant(Tenant t) async {
    _documentId(t.propertyId);
    _validate([
      InputValidation.requiredText(t.name),
      InputValidation.phone(t.phone),
      InputValidation.requiredText(t.about, max: 500),
      InputValidation.requiredText(t.propertyName),
      InputValidation.requiredText(t.roomNo, max: 30),
      InputValidation.integer('${t.rent}'),
      InputValidation.integer('${t.deposit}', min: 0),
      InputValidation.integer('${t.dueDay}', max: 31),
    ]);
    final joined = parseDateKey(t.joinedOn);
    if (joined == null ||
        t.firstDueOn != dateKey(firstRentDue(joined)) ||
        t.dueDay != joined.day ||
        t.rentSchedule != 'anniversary' ||
        normalizeWhatsAppPhone(t.phone) != t.phone) {
      throw ArgumentError('Choose a valid move-in date and mobile number.');
    }
    await _col('tenants').add(t.toMap());
  }

  Stream<bool> automaticRemindersEnabled() => _db
      .doc('system/whatsapp')
      .snapshots()
      .map((snapshot) => snapshot.data()?['enabled'] == true);

  Stream<Map<String, dynamic>?> reminderDeliveryStatus(
          String tenantId, String month) =>
      _col('reminders')
          .doc('${tenantId}_$month')
          .snapshots()
          .map((snapshot) => snapshot.data());

  Future<void> setWhatsAppReminders(Tenant tenant, bool enabled) async {
    _documentId(tenant.id);
    if (enabled &&
        (tenant.rentSchedule != 'anniversary' ||
            tenant.about.trim().isEmpty ||
            normalizeWhatsAppPhone(tenant.phone) != tenant.phone)) {
      throw ArgumentError(
          'This tenant needs a valid mobile number, About and move-in date before automatic reminders can be enabled.');
    }
    await _col('tenants').doc(tenant.id).update({
      'whatsappReminders': enabled,
      if (enabled) 'whatsappConsentAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> archiveTenant(String id) async {
    _documentId(id);
    await _col('tenants').doc(id).update({'active': false});
  }

  Future<void> addPayment(RentPayment p) async {
    _documentId(p.tenantId);
    _validate([
      InputValidation.requiredText(p.tenantName),
      InputValidation.requiredText(p.propertyName),
      InputValidation.requiredText(p.roomNo, max: 30),
      InputValidation.integer('${p.amount}'),
      InputValidation.note(p.note),
    ]);
    if (!RegExp(r'^20\d{2}-(0[1-9]|1[0-2])$').hasMatch(p.month) ||
        !['Cash', 'UPI', 'Bank transfer', 'Cheque', 'Other']
            .contains(p.method)) {
      throw ArgumentError('Choose a valid rent month and payment method.');
    }
    await _col('payments').add(p.toMap());
  }
}
