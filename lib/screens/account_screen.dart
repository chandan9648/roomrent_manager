import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/user_message.dart';
import '../widgets/app_brand.dart';
import '../widgets/app_exit_scope.dart';
import 'trash_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String success) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && success.isNotEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(userMessage(e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              icon: const Icon(Icons.logout_rounded),
              title: const Text('Sign out?'),
              content: const Text(
                  'You will need to sign in again to access your properties and rent records.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Sign out')),
              ],
            ));
    if (confirm == true && mounted) {
      await _run(() => FirebaseAuth.instance.signOut(), '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final controller = ThemeScope.maybeOf(context);
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Account',
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(user?.email ?? ''),
      const SizedBox(height: 22),
      Card(
          child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Property owner'),
              subtitle: Text(user?.emailVerified == true
                  ? 'Email verified'
                  : 'Email not verified'))),
      if (user != null && !user.emailVerified)
        Card(
            child: ListTile(
          leading: const Icon(Icons.mark_email_read_outlined),
          title: const Text('Verify email'),
          subtitle:
              const Text('Send a verification link to your email address'),
          onTap: _busy
              ? null
              : () => _run(user.sendEmailVerification,
                  'Verification email sent. Check your inbox.'),
        )),
      Card(
          child: ListTile(
        leading: const Icon(Icons.lock_reset_rounded),
        title: const Text('Reset password'),
        subtitle: const Text('Receive a secure reset link by email'),
        onTap: _busy || user?.email == null
            ? null
            : () => _run(
                () => FirebaseAuth.instance
                    .sendPasswordResetEmail(email: user!.email!),
                'Password reset email sent.'),
      )),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(children: [
                    Icon(Icons.brightness_6_outlined),
                    SizedBox(width: 12),
                    Text('Appearance')
                  ]),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ThemeMode>(
                    key: ValueKey(controller?.mode),
                    initialValue: controller?.mode ?? ThemeMode.system,
                    decoration: const InputDecoration(labelText: 'App theme'),
                    items: const [
                      DropdownMenuItem(
                          value: ThemeMode.system,
                          child: Text('Use device setting')),
                      DropdownMenuItem(
                          value: ThemeMode.light, child: Text('Light')),
                      DropdownMenuItem(
                          value: ThemeMode.dark, child: Text('Dark')),
                    ],
                    onChanged: (value) {
                      if (value != null) controller?.setMode(value);
                    },
                  ),
                ],
              ))),
      Card(
          child: ListTile(
        leading: const Icon(Icons.delete_outline_rounded),
        title: const Text('Trash'),
        subtitle:
            const Text('Restore deleted properties, tenants and payments'),
        trailing: const Icon(Icons.chevron_right),
        onTap: _busy
            ? null
            : () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (context) => const TrashScreen())),
      )),
      const Card(
          child: ListTile(
        leading: Icon(Icons.privacy_tip_outlined),
        title: Text('Your records are private'),
        subtitle: Text(
            'Access is linked to your signed-in account. Keep your password private.'),
      )),
      Card(
          child: ListTile(
        leading: const Icon(Icons.info_outline),
        title: const Text('About RoomRent Manager'),
        subtitle: const Text('Version 1.0.0'),
        onTap: () => showAboutDialog(
            context: context,
            applicationName: 'RoomRent Manager',
            applicationVersion: '1.0.0',
            applicationIcon: const AppBrand(size: 52),
            children: const [
              Text('Manage properties, tenants and rent payments in one place.')
            ]),
      )),
      const SizedBox(height: 20),
      OutlinedButton.icon(
          onPressed: _busy ? null : _signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out')),
      if (supportsAppExit)
        TextButton.icon(
            onPressed: _busy ? null : () => AppExitScope.requestExit(context),
            icon: const Icon(Icons.exit_to_app),
            label: const Text('Exit app')),
      if (_busy)
        const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator())),
    ]);
  }
}
