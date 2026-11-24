import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'home_shell.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) return const FirebaseSetupScreen();
    return StreamBuilder<User?>(stream: FirebaseAuth.instance.authStateChanges(), builder: (context, snap) {
      if (snap.connectionState == ConnectionState.waiting) return const Scaffold(body: Center(child: CircularProgressIndicator()));
      return snap.data == null ? const SignInScreen() : const HomeShell();
    });
  }
}

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.cloud_off_rounded, size: 58, color: Color(0xFF3457D5)), const SizedBox(height: 18),
    Text('Connect your Firebase project', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold), textAlign: TextAlign.center), const SizedBox(height: 10),
    const Text('The app source is ready. Run `flutterfire configure` from this project folder, then enable Email/Password Authentication and Cloud Firestore in Firebase Console.', textAlign: TextAlign.center), const SizedBox(height: 18),
    const SelectableText('flutter pub get\n dart pub global activate flutterfire_cli\n flutterfire configure', textAlign: TextAlign.left),
  ])))));
}

class SignInScreen extends StatefulWidget { const SignInScreen({super.key}); @override State<SignInScreen> createState() => _SignInScreenState(); }
class _SignInScreenState extends State<SignInScreen> {
  final email = TextEditingController(), password = TextEditingController(); bool create = false, busy = false; String? error;
  Future<void> submit() async { setState(() {busy = true; error = null;}); try { if (create) { await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.text.trim(), password: password.text); } else { await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.text.trim(), password: password.text); } } on FirebaseAuthException catch(e) { setState(() => error = e.message ?? 'Authentication failed'); } finally { if (mounted) setState(() => busy = false); } }
  @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(width: 58, height: 58, decoration: BoxDecoration(color: const Color(0xFFE8EDFF), borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.apartment_rounded, color: Color(0xFF3457D5), size: 30)), const SizedBox(height: 24),
    Text(create ? 'Create your account' : 'Welcome back', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)), const SizedBox(height: 8), const Text('Your properties and rent, all in one place.'), const SizedBox(height: 28),
    TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.mail_outline))), const SizedBox(height: 14),
    TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline))), const SizedBox(height: 14),
    if (error != null) Text(error!, style: const TextStyle(color: Colors.red)), const SizedBox(height: 8),
    SizedBox(width: double.infinity, height: 52, child: FilledButton(onPressed: busy ? null : submit, child: busy ? const CircularProgressIndicator() : Text(create ? 'Create account' : 'Sign in'))),
    Center(child: TextButton(onPressed: () => setState(() {create = !create; error = null;}), child: Text(create ? 'Already have an account? Sign in' : 'New here? Create account'))),
  ]))))));
  @override void dispose(){email.dispose();password.dispose();super.dispose();}
}
