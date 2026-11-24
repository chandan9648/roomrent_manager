import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/rental_models.dart';
import '../services/firestore_service.dart';
import '../widgets/rental_form_sheet.dart';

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
      body: SafeArea(child: IndexedStack(index: index, children: pages)),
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
                final expected = tenants.fold<int>(0, (s, t) => s + t.rent);
                final collected =
                    paidByTenant.values.fold<int>(0, (s, v) => s + v);
                final pending = (expected - collected).clamp(0, expected);
                final due = tenants
                    .where((t) => (paidByTenant[t.id] ?? 0) < t.rent)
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
                                            style: const TextStyle(
                                                color: muted, fontSize: 12)),
                                        const SizedBox(height: 4),
                                        const Text('Overview',
                                            style: TextStyle(
                                                fontSize: 27,
                                                fontWeight: FontWeight.w800,
                                                color: ink))
                                      ])),
                                  Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(15)),
                                      child: const Icon(
                                          Icons.notifications_none_rounded,
                                          color: ink))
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
                                                  value: expected == 0
                                                      ? 0
                                                      : (collected / expected)
                                                          .clamp(0, 1),
                                                  minHeight: 8,
                                                  backgroundColor:
                                                      Colors.white24,
                                                  color:
                                                      const Color(0xFF8BE0C0))),
                                          const SizedBox(height: 10),
                                          Row(children: [
                                            Text(
                                                '${expected == 0 ? 0 : (collected / expected * 100).round()}% collected',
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
                                          color: blue)),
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
                                  const Expanded(
                                      child: Text('Rent to follow up',
                                          style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: ink))),
                                  Text('${due.length} tenants',
                                      style: const TextStyle(
                                          color: muted, fontSize: 12))
                                ]),
                                const SizedBox(height: 10),
                                if (due.isEmpty)
                                  const _EmptyState(
                                      icon: Icons.verified_rounded,
                                      title: 'All caught up!',
                                      subtitle:
                                          'No rent balance is pending for this month.'),
                                ...due.take(8).map((t) => _DueTile(
                                    tenant: t, paid: paidByTenant[t.id] ?? 0)),
                                if (due.length > 8)
                                  Center(
                                      child: TextButton(
                                          onPressed: () {},
                                          child: Text(
                                              '+ ${due.length - 8} more pending'))),
                                const SizedBox(height: 18),
                                const Text('Quick actions',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: ink)),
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
          color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 13),
        Text(value,
            style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.w800, color: ink),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 3),
        Text(title, style: const TextStyle(color: muted, fontSize: 12))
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
            color: Colors.white, borderRadius: BorderRadius.circular(17)),
        child: Row(children: [
          CircleAvatar(
              backgroundColor: const Color(0xFFEAF0FF),
              child: Text(
                  tenant.name.isEmpty ? '?' : tenant.name[0].toUpperCase(),
                  style: const TextStyle(
                      color: blue, fontWeight: FontWeight.bold))),
          const SizedBox(width: 11),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(tenant.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: ink)),
                Text(
                    '${tenant.propertyName} · Room ${tenant.roomNo} · Due ${tenant.dueDay}',
                    style: const TextStyle(color: muted, fontSize: 11))
              ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(money.format(balance),
                style:
                    const TextStyle(color: red, fontWeight: FontWeight.w800)),
            Text(paid > 0 ? 'Part-paid' : 'Unpaid',
                style: const TextStyle(color: muted, fontSize: 10))
          ])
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
              color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Icon(icon, color: blue),
            const SizedBox(height: 7),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w600, color: ink))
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
          color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Icon(icon, color: green, size: 32),
        const SizedBox(height: 8),
        Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold, color: ink)),
        const SizedBox(height: 4),
        Text(subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 12))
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
          icon: const Icon(Icons.add_circle, color: blue, size: 30)),
      child: StreamBuilder<List<PropertyUnit>>(
          stream: FirestoreService.instance.properties(),
          builder: (context, s) {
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
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18)),
                          child: Row(children: [
                            Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                    color: const Color(0xFFEAF0FF),
                                    borderRadius: BorderRadius.circular(14)),
                                child:
                                    const Icon(Icons.apartment, color: blue)),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(p.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: ink)),
                                  Text(p.address,
                                      style: const TextStyle(
                                          color: muted, fontSize: 12),
                                      maxLines: 2)
                                ])),
                            Text('${p.totalRooms} rooms',
                                style: const TextStyle(
                                    color: blue,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12))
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
          icon: const Icon(Icons.person_add_alt_1, color: blue)),
      child: StreamBuilder<List<Tenant>>(
          stream: FirestoreService.instance.tenants(),
          builder: (context, s) {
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
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(17)),
                            child: Row(children: [
                              CircleAvatar(
                                  backgroundColor: const Color(0xFFEAF0FF),
                                  child: Text(
                                      t.name.isEmpty
                                          ? '?'
                                          : t.name[0].toUpperCase(),
                                      style: const TextStyle(
                                          color: blue,
                                          fontWeight: FontWeight.bold))),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(t.name,
                                        style: const TextStyle(
                                            color: ink,
                                            fontWeight: FontWeight.bold)),
                                    Text(
                                        '${t.propertyName} · Room ${t.roomNo} · ${t.phone}',
                                        style: const TextStyle(
                                            color: muted, fontSize: 11))
                                  ])),
                              Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(money.format(t.rent),
                                        style: const TextStyle(
                                            color: ink,
                                            fontWeight: FontWeight.bold)),
                                    Text('Due ${t.dueDay}th',
                                        style: const TextStyle(
                                            color: muted, fontSize: 11))
                                  ])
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
              icon: const Icon(Icons.add_circle, color: blue, size: 29))),
      child: StreamBuilder<List<RentPayment>>(
          stream: FirestoreService.instance.payments(),
          builder: (context, s) {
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
                                color: Colors.white,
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
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: ink)),
                                    Text(
                                        '${p.propertyName} · Room ${p.roomNo} · ${monthLabel(DateTime(int.parse(p.month.split('-')[0]), int.parse(p.month.split('-')[1])))}',
                                        style: const TextStyle(
                                            color: muted, fontSize: 11))
                                  ])),
                              Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(money.format(p.amount),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: green)),
                                    Text(p.method,
                                        style: const TextStyle(
                                            color: muted, fontSize: 11))
                                  ])
                            ])))
                        .toList());
          }));
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});
  @override
  Widget build(BuildContext context) => _PageFrame(
      title: 'Account',
      subtitle: FirebaseAuth.instance.currentUser?.email ?? '',
      child: Column(children: [
        _menu(Icons.person_outline, 'Account details', 'Signed in as owner'),
        _menu(Icons.cloud_done_outlined, 'Cloud sync',
            'Your data is stored in Firebase'),
        _menu(Icons.notifications_active_outlined, 'Reminders',
            'Notification setup guide in README'),
        _menu(Icons.help_outline, 'About RoomRent Manager', 'Version 1.0.0'),
        const SizedBox(height: 20),
        SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
                onPressed: () => FirebaseAuth.instance.signOut(),
                icon: const Icon(Icons.logout, color: red),
                label: const Text('Sign out', style: TextStyle(color: red))))
      ]));
  static Widget _menu(IconData i, String t, String sub) => Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Icon(i, color: blue),
        const SizedBox(width: 13),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t,
              style: const TextStyle(fontWeight: FontWeight.bold, color: ink)),
          Text(sub, style: const TextStyle(color: muted, fontSize: 11))
        ]))
      ]));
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
                          style: const TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              color: ink)),
                      Text(subtitle,
                          style: const TextStyle(color: muted, fontSize: 12))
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
      backgroundColor: Colors.white,
      builder: (ctx) => RentalFormSheet(
          title: 'Add property',
          controllers: [name, address, rooms],
          saveLabel: 'Save property',
          onSave: () async {
            if (name.text.trim().isEmpty) return false;
            await FirestoreService.instance.addProperty(PropertyUnit(
                id: '',
                name: name.text.trim(),
                address: address.text.trim(),
                totalRooms: int.tryParse(rooms.text) ?? 0));
            return true;
          },
          children: [
            _field(name, 'Property name'),
            _field(address, 'Address'),
            _field(rooms, 'Total rooms', keyboard: TextInputType.number),
          ]));
}

Future<void> showTenantForm(BuildContext context) async {
  final props = await FirestoreService.instance.properties().first;
  if (!context.mounted) return;
  if (props.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a property first.')));
    return;
  }
  final name = TextEditingController(),
      phone = TextEditingController(),
      room = TextEditingController(),
      rent = TextEditingController(),
      deposit = TextEditingController(),
      day = TextEditingController(text: '1');
  String propertyId = props.first.id;
  await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) =>
              RentalFormSheet(
                title: 'Add tenant',
                controllers: [name, phone, room, rent, deposit, day],
                saveLabel: 'Save tenant',
                onSave: () async {
                  final p = props.firstWhere((p) => p.id == propertyId);
                  if (name.text.trim().isEmpty || int.tryParse(rent.text) == null) {
                    return false;
                  }
                  await FirestoreService.instance.addTenant(Tenant(
                      id: '',
                      name: name.text.trim(),
                      phone: phone.text.trim(),
                      propertyId: p.id,
                      propertyName: p.name,
                      roomNo: room.text.trim(),
                      rent: int.parse(rent.text),
                      deposit: int.tryParse(deposit.text) ?? 0,
                      dueDay: (int.tryParse(day.text) ?? 1).clamp(1, 28),
                      joinedAt: DateTime.now()));
                  return true;
                },
                children: [
                _field(name, 'Tenant full name'),
                _field(phone, 'Phone number', keyboard: TextInputType.phone),
                DropdownButtonFormField<String>(
                    initialValue: propertyId,
                    decoration: const InputDecoration(labelText: 'Property'),
                    items: props
                        .map((p) =>
                            DropdownMenuItem(value: p.id, child: Text(p.name)))
                        .toList(),
                    onChanged: (v) =>
                        setLocal(() => propertyId = v ?? propertyId)),
                _field(room, 'Room number'),
                _field(rent, 'Monthly rent (₹)',
                    keyboard: TextInputType.number),
                _field(deposit, 'Security deposit (₹)',
                    keyboard: TextInputType.number),
                _field(day, 'Rent due day (1–28)',
                    keyboard: TextInputType.number),
              ])));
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
  DateTime selected = DateTime.now();
  await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) =>
              RentalFormSheet(
                title: 'Collect rent',
                controllers: [amount, note],
                saveLabel: 'Save payment',
                onSave: () async {
                  final t = tenants.firstWhere((t) => t.id == tenantId);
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
                    onChanged: (v) => setLocal(() => tenantId = v ?? tenantId)),
                _field(amount, 'Amount received (₹)',
                    keyboard: TextInputType.number),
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
                    title: Text('For month: ${monthLabel(selected)}'),
                    trailing: const Icon(Icons.calendar_month, color: blue),
                    onTap: () async {
                      final d = await showDatePicker(
                          context: ctx,
                          initialDate: selected,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100));
                      if (d != null && ctx.mounted) {
                        setLocal(() => selected = d);
                      }
                    }),
                _field(note, 'Note (optional)'),
              ])));
}

Widget _field(TextEditingController c, String label,
        {TextInputType? keyboard}) =>
    Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
            controller: c,
            keyboardType: keyboard,
            decoration: InputDecoration(labelText: label)));

