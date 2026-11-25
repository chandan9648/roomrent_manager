import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/rental_models.dart';
import '../models/record_type.dart';
import '../services/firestore_service.dart';
import '../utils/user_message.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});
  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  final _ownerId = FirebaseAuth.instance.currentUser?.uid;
  late final _properties =
      FirestoreService.instance.properties(includeDeleted: true);
  late final _tenants = FirestoreService.instance
      .tenants(activeOnly: false, includeDeleted: true);
  late final _payments =
      FirestoreService.instance.payments(includeDeleted: true);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Trash')),
        body: StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (context, auth) {
              if (FirebaseAuth.instance.currentUser?.uid != _ownerId ||
                  _ownerId == null) {
                return const Center(
                    child: Text('Please sign in to access your Trash.'));
              }
              return StreamBuilder<List<PropertyUnit>>(
                stream: _properties,
                builder: (context, properties) => StreamBuilder<List<Tenant>>(
                  stream: _tenants,
                  builder: (context, tenants) =>
                      StreamBuilder<List<RentPayment>>(
                          stream: _payments,
                          builder: (context, payments) {
                            final error = properties.error ??
                                tenants.error ??
                                payments.error;
                            if (error != null) {
                              return Center(
                                  child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Text(userMessage(error),
                                          textAlign: TextAlign.center)));
                            }
                            if (!properties.hasData ||
                                !tenants.hasData ||
                                !payments.hasData) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }
                            final entries = <_TrashEntry>[
                              for (final p
                                  in properties.data!.where((p) => p.deleted))
                                _TrashEntry(
                                    RecordType.property,
                                    p.id,
                                    p.name,
                                    '${p.totalRooms} rooms · ${p.address}',
                                    p.deletedAt),
                              for (final t
                                  in tenants.data!.where((t) => t.deleted))
                                _TrashEntry(
                                    RecordType.tenant,
                                    t.id,
                                    t.name,
                                    '${t.propertyName} · Room ${t.roomNo}',
                                    t.deletedAt),
                              for (final p
                                  in payments.data!.where((p) => p.deleted))
                                _TrashEntry(
                                    RecordType.payment,
                                    p.id,
                                    p.tenantName,
                                    '${NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(p.amount)} · ${rentMonthLabel(p.month)} · ${p.propertyName}',
                                    p.deletedAt),
                            ]..sort((a, b) => (b.deletedAt ?? DateTime(1970))
                                .compareTo(a.deletedAt ?? DateTime(1970)));
                            return ListView(
                                padding: const EdgeInsets.all(20),
                                children: [
                                  const Text(
                                      'Deleted records stay here until you restore them. Payments in Trash are excluded from totals. Deleting a property or tenant keeps existing payment history.'),
                                  const SizedBox(height: 20),
                                  if (entries.isEmpty)
                                    const Padding(
                                        padding: EdgeInsets.all(32),
                                        child: Column(children: [
                                          Icon(Icons.delete_outline_rounded,
                                              size: 48),
                                          SizedBox(height: 12),
                                          Text('Trash is empty'),
                                        ])),
                                  for (final entry in entries)
                                    _TrashEntryTile(
                                        key: ValueKey(
                                            '${entry.type.collection}/${entry.id}'),
                                        entry: entry,
                                        ownerId: _ownerId),
                                ]);
                          }),
                ),
              );
            }),
      );
}

class _TrashEntry {
  const _TrashEntry(
      this.type, this.id, this.title, this.subtitle, this.deletedAt);
  final RecordType type;
  final String id, title, subtitle;
  final DateTime? deletedAt;
}

class _TrashEntryTile extends StatefulWidget {
  const _TrashEntryTile(
      {super.key, required this.entry, required this.ownerId});
  final _TrashEntry entry;
  final String ownerId;
  @override
  State<_TrashEntryTile> createState() => _TrashEntryTileState();
}

class _TrashEntryTileState extends State<_TrashEntryTile> {
  bool _busy = false;
  Future<void> _restore() async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await FirestoreService.instance.setRecordDeleted(
          widget.entry.type, widget.entry.id,
          deleted: false, ownerId: widget.ownerId);
      if (messenger.mounted) {
        messenger
            .showSnackBar(const SnackBar(content: Text('Record restored.')));
      }
    } catch (error) {
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(userMessage(error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    return Card(
        child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      leading: Icon(switch (entry.type) {
        RecordType.property => Icons.apartment_rounded,
        RecordType.tenant => Icons.person_outline,
        RecordType.payment => Icons.receipt_long_outlined,
      }),
      title: Text(entry.title),
      subtitle: Text('${entry.type.label.toUpperCase()} · ${entry.subtitle}'),
      trailing: _busy
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2))
          : IconButton(
              tooltip: 'Restore ${entry.type.label}: ${entry.title}',
              onPressed: _restore,
              icon: const Icon(Icons.restore_from_trash_rounded)),
    ));
  }
}
