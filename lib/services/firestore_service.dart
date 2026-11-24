import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/rental_models.dart';

class FirestoreService {
  FirestoreService._();
  static final instance = FirestoreService._();
  final _db = FirebaseFirestore.instance;
  String get uid => FirebaseAuth.instance.currentUser!.uid;
  CollectionReference<Map<String, dynamic>> _col(String name) => _db.collection('users').doc(uid).collection(name);

  Stream<List<PropertyUnit>> properties() => _col('properties').orderBy('createdAt', descending: true).snapshots().map((s) => s.docs.map((d) => PropertyUnit.fromMap(d.id, d.data())).toList());
  Stream<List<Tenant>> tenants({bool activeOnly = true}) => _col('tenants').snapshots().map((s) => s.docs.map((d) => Tenant.fromMap(d.id, d.data())).where((t) => !activeOnly || t.active).toList());
  Stream<List<RentPayment>> payments() => _col('payments').orderBy('paidAt', descending: true).snapshots().map((s) => s.docs.map((d) => RentPayment.fromMap(d.id, d.data())).toList());

  Future<void> addProperty(PropertyUnit p) => _col('properties').add(p.toMap());
  Future<void> addTenant(Tenant t) => _col('tenants').add(t.toMap());
  Future<void> updateTenant(String id, Map<String, dynamic> data) => _col('tenants').doc(id).update(data);
  Future<void> deleteTenant(String id) => _col('tenants').doc(id).update({'active': false});
  Future<void> addPayment(RentPayment p) => _col('payments').add(p.toMap());
  Future<void> deleteProperty(String id) => _col('properties').doc(id).delete();
}
