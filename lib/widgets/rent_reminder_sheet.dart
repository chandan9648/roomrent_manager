import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/rental_models.dart';
import '../services/firestore_service.dart';
import '../utils/rent_reminder.dart';
import '../utils/user_message.dart';

Future<void> showRentReminder(BuildContext context, Tenant tenant) async {
  await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => RentReminderSheet(tenant: tenant));
}

class RentReminderSheet extends StatefulWidget {
  const RentReminderSheet({super.key, required this.tenant});
  final Tenant tenant;
  @override
  State<RentReminderSheet> createState() => _RentReminderSheetState();
}

class _RentReminderSheetState extends State<RentReminderSheet> {
  late Tenant _tenant = widget.tenant;
  late final _payments = FirestoreService.instance.payments();
  late final _enabled = FirestoreService.instance.automaticRemindersEnabled();
  bool _busy = false;

  Future<void> _setEnabled(bool value) async {
    if (_busy) return;
    if (value) {
      final consent = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                title: const Text('Enable WhatsApp reminders?'),
                content: const Text(
                    'Confirm that this tenant agreed to receive monthly rent reminders from you. You can turn them off here whenever they ask.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Tenant agreed'))
                ],
              ));
      if (consent != true || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      await FirestoreService.instance.setWhatsAppReminders(_tenant, value);
      if (mounted) {
        setState(() => _tenant = Tenant.fromMap(_tenant.id, {
              ..._tenant.toMap(),
              'whatsappReminders': value,
              'joinedAt': _tenant.joinedAt,
            }));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(userMessage(error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: StreamBuilder<List<RentPayment>>(
            stream: _payments,
            builder: (context, payments) {
              if (payments.hasError) {
                return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(userMessage(payments.error!)));
              }
              if (!payments.hasData) {
                return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()));
              }
              final reminder =
                  RentReminder(_tenant, payments.data!, DateTime.now());
              return SingleChildScrollView(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(children: [
                      Expanded(
                          child: Text(_tenant.name,
                              style: Theme.of(context).textTheme.titleLarge)),
                      IconButton(
                          tooltip: 'Close',
                          onPressed:
                              _busy ? null : () => Navigator.pop(context),
                          icon: const Icon(Icons.close))
                    ]),
                    Text(
                        '${_tenant.phone} · ${_tenant.propertyName} · Room ${_tenant.roomNo}'),
                    if (_tenant.about.isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(_tenant.about)),
                    const SizedBox(height: 8),
                    Text(
                        'Move-in: ${DateFormat('d MMM yyyy').format(_tenant.startDate)}'),
                    Text(_tenant.rentSchedule == 'anniversary'
                        ? 'First rent due: ${DateFormat('d MMM yyyy').format(_tenant.firstDueDate)}'
                        : 'Existing calendar billing: due on day ${_tenant.dueDay}'),
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        value: _tenant.whatsappReminders,
                        onChanged: _busy ? null : _setEnabled,
                        title: const Text('Monthly WhatsApp reminders'),
                        subtitle: const Text(
                            'On the due date at 9:00 AM IST. Fully paid months are skipped.')),
                    StreamBuilder<bool>(
                        stream: _enabled,
                        builder: (context, status) => Text(
                            status.data == true
                                ? 'Automatic reminder service is active.'
                                : 'Automatic service is not activated yet. You can open the reminder in WhatsApp below.',
                            style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant))),
                    StreamBuilder<Map<String, dynamic>?>(
                        stream: FirestoreService.instance
                            .reminderDeliveryStatus(
                                _tenant.id, monthKey(reminder.month)),
                        builder: (context, snapshot) {
                          final status = snapshot.data?['status'];
                          final label = switch (status) {
                            'accepted' =>
                              'This month’s reminder was accepted by WhatsApp. Delivery is not yet confirmed.',
                            'sending' =>
                              'Reminder submission is in progress. Do not send a duplicate.',
                            'unknown' =>
                              'Submission status is uncertain. Check WhatsApp before sending again.',
                            'failed' =>
                              'Automatic reminder could not be submitted. You can review and send it manually.',
                            _ => '',
                          };
                          return label.isEmpty
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(label));
                        }),
                    const SizedBox(height: 16),
                    const Text('WhatsApp message preview',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    if (reminder.outstanding == 0)
                      const Text(
                          'This rent month is fully paid. No reminder is needed.')
                    else ...[
                      Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(14)),
                          child: SelectableText(reminder.message)),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                          onPressed: _busy || reminder.whatsappUri == null
                              ? null
                              : () async {
                                  try {
                                    final opened = await launchUrl(
                                        reminder.whatsappUri!,
                                        mode: LaunchMode.externalApplication);
                                    if (!opened) {
                                      throw StateError(
                                          'Could not open WhatsApp. Copy the message and send it from WhatsApp.');
                                    }
                                  } catch (error) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                              content:
                                                  Text(userMessage(error))));
                                    }
                                  }
                                },
                          icon: const Icon(Icons.chat_outlined),
                          label: const Text('Open in WhatsApp')),
                      TextButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(
                                ClipboardData(text: reminder.message));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Reminder copied.')));
                            }
                          },
                          icon: const Icon(Icons.copy_outlined),
                          label: const Text('Copy message')),
                      const Text(
                          'Opening WhatsApp does not send the message. Review it and tap Send in WhatsApp.'),
                    ],
                  ]));
            }),
      );
}
