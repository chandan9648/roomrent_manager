import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/rental_models.dart';
import '../services/firestore_service.dart';
import '../widgets/rental_form_sheet.dart';
import '../widgets/app_brand.dart';
import '../widgets/app_exit_scope.dart';
import '../utils/user_message.dart';
import '../utils/validation.dart';
import '../models/rent_summary.dart';
import 'account_screen.dart';
import '../theme/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/record_type.dart';
import '../widgets/delete_record_button.dart';
import '../widgets/tenant_form_sheet.dart';
import '../widgets/rent_reminder_sheet.dart';

const ink = Color(0xFF172554),
    blue = Color(0xFF3457D5),
    muted = Color(0xFF718096),
    green = Color(0xFF15966B),
    red = Color(0xFFD94B55),
    amber = Color(0xFFE49A22);
final money =
    NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  final pages = const [
    DashboardScreen(),
    PropertiesScreen(),
    TenantsScreen(),
    PaymentsScreen(),
    AccountScreen()
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: const Text('RoomRent Manager',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          actions: [
            const ThemeToggleButton(),
            if (supportsAppExit)
              IconButton(
                  tooltip: 'Exit app',
                  onPressed: () => AppExitScope.requestExit(context),
                  icon: const Icon(Icons.exit_to_app))
          ]),
      body: SafeArea(child: pages[index]),
      bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (v) => setState(() => index = v),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.grid_view_rounded), label: 'Home'),
            NavigationDestination(
                icon: Icon(Icons.apartment_rounded), label: 'Rooms'),
            NavigationDestination(
                icon: Icon(Icons.people_alt_outlined), label: 'Tenants'),
            NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined), label: 'Payments'),
            NavigationDestination(
                icon: Icon(Icons.person_outline), label: 'Account')
          ]));
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<List<Tenant>>(
      stream: FirestoreService.instance.tenants(),
      builder: (context, ts) => StreamBuilder<List<PropertyUnit>>(
          stream: FirestoreService.instance.properties(),
          builder: (context, ps) => StreamBuilder<List<RentPayment>>(
              stream: FirestoreService.instance.payments(),
              builder: (context, pays) {
                final tenants = ts.data ?? [];
                final properties = ps.data ?? [];
                final payments = pays.data ?? [];
                final now = DateTime.now();
                final key = monthKey(now);
                final paidByTenant = <String, int>{};
                for (final p in payments.where((p) => p.month == key)) {
                  paidByTenant[p.tenantId] =
                      (paidByTenant[p.tenantId] ?? 0) + p.amount;
                }
                if (ts.hasError || ps.hasError || pays.hasError) {
                  return _DataError(error: ts.error ?? ps.error ?? pays.error!);
                }
                if (!ts.hasData || !ps.hasData || !pays.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final summary = RentSummary(tenants, payments, now);
                final expected = summary.expected;
                final collected = summary.collected;
                final pending = summary.pending;
                final due = tenants
                    .where((t) =>
                        t.billedInMonth(now) &&
                        (paidByTenant[t.id] ?? 0) < t.rent)
                    .toList()
                  ..sort((a, b) => a.dueDay.compareTo(b.dueDay));
                return RefreshIndicator(
                    onRefresh: () async {
                      await Future<void>.delayed(
                          const Duration(milliseconds: 350));
                    },
                    child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverPadding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 14, 20, 26),
                              sliver: SliverList(
                                  delegate: SliverChildListDelegate([
                                Row(children: [
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        Text(
                                            DateFormat('EEEE, d MMMM')
                                                .format(now),
                                            style: TextStyle(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                                fontSize: 12)),
                                        const SizedBox(height: 4),
                                        Text('Overview',
                                            style: TextStyle(
                                                fontSize: 27,
                                                fontWeight: FontWeight.w800,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface))
                                      ])),
                                  const AppBrand(size: 44),
                                ]),
                                const SizedBox(height: 20),
                                Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF1C347A),
                                              Color(0xFF3457D5)
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight),
                                        borderRadius:
                                            BorderRadius.circular(24)),
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text('EXPECTED RENT THIS MONTH',
                                              style: TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 11,
                                                  letterSpacing: 1,
                                                  fontWeight: FontWeight.w700)),
                                          const SizedBox(height: 8),
                                          Text(money.format(expected),
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 30,
                                                  fontWeight: FontWeight.w800)),
                                          const SizedBox(height: 18),
                                          ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              child: LinearProgressIndicator(
                                                  value: summary
                                                          .collectionPercent /
                                                      100,
                                                  minHeight: 8,
                                                  backgroundColor:
                                                      Colors.white24,
                                                  color:
                                                      const Color(0xFF8BE0C0))),
                                          const SizedBox(height: 10),
                                          Row(children: [
                                            Text(
                                                '${summary.collectionPercent}% collected',
                                                style: const TextStyle(
                                                    color: Colors.white)),
                                            const Spacer(),
                                            Text(monthLabel(now),
                                                style: const TextStyle(
                                                    color: Colors.white70))
                                          ])
                                        ])),
                                const SizedBox(height: 16),
                                Row(children: [
                                  Expanded(
                                      child: _StatCard(
                                          title: 'Collected',
                                          value: money.format(collected),
                                          icon: Icons.check_circle_outline,
                                          color: green)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                      child: _StatCard(
                                          title: 'Pending',
                                          value: money.format(pending),
                                          icon: Icons.schedule_rounded,
                                          color: red))
                                ]),
                                const SizedBox(height: 10),
                                Row(children: [
                                  Expanded(
                                      child: _StatCard(
                                          title: 'Properties',
                                          value: '${properties.length}',
                                          icon: Icons.apartment_rounded,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                      child: _StatCard(
                                          title: 'Occupied rooms',
                                          value: '${tenants.length}',
                                          icon: Icons.meeting_room_outlined,
                                          color: amber))
                                ]),
                                const SizedBox(height: 26),
                                Row(children: [
                                  Expanded(
                                      child: Text('Rent to follow up',
                                          style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface))),
                                  Text('${due.length} tenants',
                                      style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                          fontSize: 12))
                                ]),
                                const SizedBox(height: 10),
                                if (due.isEmpty)
                                  const _EmptyState(
                                      icon: Icons.verified_rounded,
                                      title: 'All caught up!',
                                      subtitle:
                                          'No rent balance is pending for this month.'),
                                ...due.map((t) => _DueTile(
                                    tenant: t, paid: paidByTenant[t.id] ?? 0)),
                                const SizedBox(height: 18),
                                Text('Quick actions',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface)),
                                const SizedBox(height: 12),
                                Row(children: [
                                  Expanded(
                                      child: _QuickAction(
                                          icon: Icons.person_add_alt_1,
                                          label: 'Add tenant',
                                          onTap: () =>
                                              showTenantForm(context))),
                                  const SizedBox(width: 10),
                                  Expanded(
                                      child: _QuickAction(
                                          icon: Icons.add_home_work_outlined,
                                          label: 'Add property',
                                          onTap: () =>
                                              showPropertyForm(context))),
                                  const SizedBox(width: 10),
                                  Expanded(
                                      child: _QuickAction(
                                          icon: Icons.currency_rupee,
                                          label: 'Collect rent',
                                          onTap: () => showPaymentForm(
                                              context, tenants, payments)))
                                ]),
                              ])))
                        ]));
              })));
}

class _StatCard extends StatelessWidget {
  final String title, value;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.title,
      required this.value,
      required this.icon,
      required this.color});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 13),
        Text(value,
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 3),
        Text(title,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12))
      ]));
}

class _DueTile extends StatelessWidget {
  final Tenant tenant;
  final int paid;
  const _DueTile({required this.tenant, required this.paid});
  @override
  Widget build(BuildContext context) {
    final balance = (tenant.rent - paid).clamp(0, tenant.rent);
    return Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(17)),
        child: Row(children: [
          CircleAvatar(
              backgroundColor: const Color(0xFFEAF0FF),
              child: Text(
                  tenant.name.isEmpty ? '?' : tenant.name[0].toUpperCase(),
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold))),
          const SizedBox(width: 11),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(tenant.name,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface)),
                Text(
                    '${tenant.propertyName} · Room ${tenant.roomNo} · Due ${tenant.dueDay}',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 11))
              ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(money.format(balance),
                style:
                    const TextStyle(color: red, fontWeight: FontWeight.w800)),
            Text(paid > 0 ? 'Part-paid' : 'Unpaid',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 10))
          ]),
          IconButton(
              tooltip: 'WhatsApp rent reminder',
              onPressed: () => showRentReminder(context, tenant),
              icon: const Icon(Icons.chat_outlined)),
        ]));
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction(
      {required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 7),
          decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 7),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface))
          ])));
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const _EmptyState(
      {required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Icon(icon, color: green, size: 32),
        const SizedBox(height: 8),
        Text(title,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 4),
        Text(subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12))
      ]));
}

class PropertiesScreen extends StatelessWidget {
  const PropertiesScreen({super.key});
  @override
  Widget build(BuildContext context) => _PageFrame(
      title: 'Properties',
      subtitle: 'Manage your buildings and rooms',
      action: IconButton(
          onPressed: () => showPropertyForm(context),
          icon: Icon(Icons.add_circle,
              color: Theme.of(context).colorScheme.primary, size: 30)),
      child: StreamBuilder<List<PropertyUnit>>(
          stream: FirestoreService.instance.properties(),
          builder: (context, s) {
            if (s.hasError) return _DataError(error: s.error!);
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = s.data ?? [];
            return list.isEmpty
                ? const _EmptyState(
                    icon: Icons.apartment_outlined,
                    title: 'No properties yet',
                    subtitle:
                        'Add your first property to start tracking rooms and rent.')
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (c, i) {
                      final p = list[i];
                      return Container(
                          padding: const EdgeInsets.all(17),
                          decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(18)),
                          child: Row(children: [
                            Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                    color: const Color(0xFFEAF0FF),
                                    borderRadius: BorderRadius.circular(14)),
                                child: Icon(Icons.apartment,
                                    color:
                                        Theme.of(context).colorScheme.primary)),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(p.name,
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface)),
                                  Text(p.address,
                                      style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                          fontSize: 12),
                                      maxLines: 2)
                                ])),
                            Text('${p.totalRooms} rooms',
                                style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12)),
                            _deleteAction(RecordType.property, p.id, p.name,
                                'This property will move to Trash and disappear from Rooms and new tenant assignments. Existing tenants and payment history will stay.'),
                          ]));
                    });
          }));
}

class TenantsScreen extends StatelessWidget {
  const TenantsScreen({super.key});
  @override
  Widget build(BuildContext context) => _PageFrame(
      title: 'Tenants',
      subtitle: 'People staying in your rooms',
      action: IconButton(
          onPressed: () => showTenantForm(context),
          icon: Icon(Icons.person_add_alt_1,
              color: Theme.of(context).colorScheme.primary)),
      child: StreamBuilder<List<Tenant>>(
          stream: FirestoreService.instance.tenants(),
          builder: (context, s) {
            if (s.hasError) return _DataError(error: s.error!);
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = s.data ?? [];
            return list.isEmpty
                ? const _EmptyState(
                    icon: Icons.people_outline,
                    title: 'No tenants added',
                    subtitle: 'Add tenant details and assign a room.')
                : Column(
                    children: list
                        .map((t) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(17)),
                            child: Row(children: [
                              CircleAvatar(
                                  backgroundColor: const Color(0xFFEAF0FF),
                                  child: Text(
                                      t.name.isEmpty
                                          ? '?'
                                          : t.name[0].toUpperCase(),
                                      style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                          fontWeight: FontWeight.bold))),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(t.name,
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            fontWeight: FontWeight.bold)),
                                    Text(
                                        '${t.propertyName} · Room ${t.roomNo} · ${t.phone}',
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontSize: 11))
                                  ])),
                              Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(money.format(t.rent),
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            fontWeight: FontWeight.bold)),
                                    Text('Due ${t.dueDay}',
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontSize: 11))
                                  ]),
                              Column(mainAxisSize: MainAxisSize.min, children: [
                                IconButton(
                                    tooltip:
                                        'Tenant details and WhatsApp reminder',
                                    onPressed: () =>
                                        showRentReminder(context, t),
                                    icon: const Icon(Icons.chat_outlined)),
                                _deleteAction(
                                    RecordType.tenant,
                                    t.id,
                                    '${t.name} · Room ${t.roomNo}',
                                    'This tenant will move to Trash and be removed from the active tenant list and expected rent totals. Existing payment history will stay.'),
                              ]),
                            ])))
                        .toList());
          }));
}

class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});
  @override
  Widget build(BuildContext context) => _PageFrame(
      title: 'Payments',
      subtitle: 'Rent collection history',
      action: StreamBuilder<List<Tenant>>(
          stream: FirestoreService.instance.tenants(),
          builder: (c, s) => IconButton(
              onPressed: () => showPaymentForm(context, s.data ?? [], const []),
              icon: Icon(Icons.add_circle,
                  color: Theme.of(context).colorScheme.primary, size: 29))),
      child: StreamBuilder<List<RentPayment>>(
          stream: FirestoreService.instance.payments(),
          builder: (context, s) {
            if (s.hasError) return _DataError(error: s.error!);
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = s.data ?? [];
            return list.isEmpty
                ? const _EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No payments recorded',
                    subtitle: 'Collected rent will appear here.')
                : Column(
                    children: list
                        .map((p) => Container(
                            margin: const EdgeInsets.only(bottom: 9),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(17)),
                            child: Row(children: [
                              Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                      color: const Color(0xFFE7F7F0),
                                      borderRadius: BorderRadius.circular(13)),
                                  child: const Icon(Icons.check, color: green)),
                              const SizedBox(width: 11),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(p.tenantName,
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface)),
                                    Text(
                                        '${p.propertyName} · Room ${p.roomNo} · ${rentMonthLabel(p.month)}',
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontSize: 11))
                                  ])),
                              Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(money.format(p.amount),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: green)),
                                    Text(p.method,
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontSize: 11))
                                  ]),
                              _deleteAction(
                                  RecordType.payment,
                                  p.id,
                                  '${p.tenantName} · ${money.format(p.amount)} · ${rentMonthLabel(p.month)}',
                                  'This payment will move to Trash and be excluded from rent collection totals. Any applicable pending rent will increase. This does not refund or reverse a bank or UPI payment.'),
                            ])))
                        .toList());
          }));
}

Widget _deleteAction(RecordType type, String id, String name, String warning) {
  final service = FirestoreService.instance;
  final ownerId = FirebaseAuth.instance.currentUser!.uid;
  final label = '${type.label[0].toUpperCase()}${type.label.substring(1)}';
  return DeleteRecordButton(
    key: ValueKey('${type.collection}/$id'),
    label: label,
    name: name,
    warning: warning,
    onDelete: () =>
        service.setRecordDeleted(type, id, deleted: true, ownerId: ownerId),
    onRestore: () =>
        service.setRecordDeleted(type, id, deleted: false, ownerId: ownerId),
  );
}

class _PageFrame extends StatelessWidget {
  final String title, subtitle;
  final Widget? action, child;
  const _PageFrame(
      {required this.title, required this.subtitle, this.action, this.child});
  @override
  Widget build(BuildContext context) => CustomScrollView(slivers: [
        SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
            sliver: SliverList(
                delegate: SliverChildListDelegate([
              Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              color: Theme.of(context).colorScheme.onSurface)),
                      Text(subtitle,
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 12))
                    ])),
                if (action != null) action!
              ]),
              const SizedBox(height: 20),
              if (child != null) child!
            ])))
      ]);
}

Future<void> showPropertyForm(BuildContext context) async {
  final name = TextEditingController(),
      address = TextEditingController(),
      rooms = TextEditingController();
  await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) => RentalFormSheet(
          title: 'Add property',
          controllers: [name, address, rooms],
          saveLabel: 'Save property',
          onSave: () async {
            await FirestoreService.instance.addProperty(PropertyUnit(
                id: '',
                name: name.text.trim(),
                address: address.text.trim(),
                totalRooms: int.parse(rooms.text.trim())));
            return true;
          },
          children: [
            _field(name, 'Property name'),
            _field(address, 'Address',
                validator: (v) => InputValidation.requiredText(v, max: 500)),
            _field(rooms, 'Total rooms',
                keyboard: TextInputType.number,
                validator: (v) => InputValidation.integer(v, max: 10000)),
          ]));
}

Future<void> showTenantForm(BuildContext context) async {
  List<PropertyUnit> props;
  try {
    props = await FirestoreService.instance.properties().first;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(userMessage(error))));
    }
    return;
  }
  if (!context.mounted) return;
  if (props.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a property first.')));
    return;
  }
  await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => TenantFormSheet(properties: props));
}

Future<void> showPaymentForm(BuildContext context, List<Tenant> tenants,
    List<RentPayment> existing) async {
  if (tenants.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a tenant before recording rent.')));
    return;
  }
  final amount = TextEditingController(), note = TextEditingController();
  String tenantId = tenants.first.id, method = 'Cash';
  DateTime selected = tenants.first.billedInMonth(DateTime.now())
      ? DateTime.now()
      : tenants.first.firstDueDate;
  await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) => RentalFormSheet(
              title: 'Collect rent',
              controllers: [amount, note],
              saveLabel: 'Save payment',
              onSave: () async {
                final t = tenants.firstWhere((t) => t.id == tenantId);
                if (!t.billedInMonth(selected)) {
                  throw ArgumentError(
                      'Choose a month on or after the first rent due date.');
                }
                final n = int.tryParse(amount.text);
                if (n == null || n <= 0) return false;
                await FirestoreService.instance.addPayment(RentPayment(
                    id: '',
                    tenantId: t.id,
                    tenantName: t.name,
                    propertyName: t.propertyName,
                    roomNo: t.roomNo,
                    month: monthKey(selected),
                    amount: n,
                    method: method,
                    note: note.text.trim(),
                    paidAt: DateTime.now()));
                return true;
              },
              children: [
                DropdownButtonFormField<String>(
                    initialValue: tenantId,
                    decoration:
                        const InputDecoration(labelText: 'Select tenant'),
                    items: tenants
                        .map((t) => DropdownMenuItem(
                            value: t.id,
                            child: Text('${t.name} · ${t.roomNo}')))
                        .toList(),
                    onChanged: (v) => setLocal(() {
                          tenantId = v ?? tenantId;
                          final tenant =
                              tenants.firstWhere((t) => t.id == tenantId);
                          if (!tenant.billedInMonth(selected)) {
                            selected = tenant.firstDueDate;
                          }
                        })),
                _field(amount, 'Amount received (₹)',
                    keyboard: TextInputType.number,
                    validator: (v) => InputValidation.integer(v)),
                DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration:
                        const InputDecoration(labelText: 'Payment method'),
                    items: ['Cash', 'UPI', 'Bank transfer', 'Cheque', 'Other']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) => setLocal(() => method = v ?? method)),
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Rent due month: ${monthLabel(selected)}'),
                    trailing: Icon(Icons.calendar_month,
                        color: Theme.of(context).colorScheme.primary),
                    onTap: () async {
                      final d = await showDatePicker(
                          context: ctx,
                          initialDate: selected,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2099, 12, 31));
                      if (d != null && ctx.mounted) {
                        setLocal(() => selected = d);
                      }
                    }),
                _field(note, 'Note (optional)',
                    validator: InputValidation.note),
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                        'Record payments only after checking that you received the money.',
                        style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12))),
              ])));
}

Widget _field(TextEditingController c, String label,
        {TextInputType? keyboard, String? Function(String?)? validator}) =>
    Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
            controller: c,
            validator: validator ?? InputValidation.requiredText,
            textCapitalization: keyboard == null
                ? TextCapitalization.sentences
                : TextCapitalization.none,
            keyboardType: keyboard,
            decoration: InputDecoration(labelText: label)));

class _DataError extends StatelessWidget {
  const _DataError({required this.error});
  final Object error;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_outlined, size: 36, color: red),
          const SizedBox(height: 12),
          const Text('Unable to load your records',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(userMessage(error), textAlign: TextAlign.center),
        ]),
      );
}
