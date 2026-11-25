import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/user_message.dart';
import '../utils/validation.dart';
import '../widgets/app_brand.dart';
import '../widgets/app_exit_scope.dart';
import '../theme/app_theme.dart';
import 'home_shell.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) return const FirebaseSetupScreen();
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          return const Scaffold(
              body: Center(
                  child: Text(
                      'Unable to check your account. Please restart the app.')));
        }
        return snap.data == null
            ? const SignInScreen()
            : HomeShell(key: ValueKey(snap.data!.uid));
      },
    );
  }
}

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: SafeArea(
            child: Center(
                child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off_rounded, size: 58, color: Color(0xFF3457D5)),
            SizedBox(height: 18),
            Text('Service unavailable',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text(
                'RoomRent Manager could not connect to its services. Please try again later or contact support.',
                textAlign: TextAlign.center),
          ]),
        ))),
      );
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final email = TextEditingController(), password = TextEditingController();
  bool create = false, busy = false, _obscure = true;
  String? error;

  Future<void> submit() async {
    if (busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final address = email.text.trim();
    final secret = password.text;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (create) {
        await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: address, password: secret);
      } else {
        await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: address, password: secret);
      }
      TextInput.finishAutofillContext();
    } catch (e) {
      if (mounted) setState(() => error = userMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (busy) return;
    final invalid = InputValidation.email(email.text);
    if (invalid != null) {
      setState(() =>
          error = 'Enter your email address above to reset your password.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    const resetMessage =
        'If an account exists for this email, a password reset link has been sent.';
    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: email.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text(resetMessage)));
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        if (e.code == 'user-not-found') {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text(resetMessage)));
        } else {
          setState(() => error = userMessage(e));
        }
      }
    } catch (e) {
      if (mounted) setState(() => error = userMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
            child: Center(
                child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: AutofillGroup(
                child: Form(
              key: _form,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      AppBrand(size: 72),
                      Spacer(),
                      ThemeToggleButton()
                    ]),
                    const SizedBox(height: 16),
                    Text('RoomRent Manager',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 24),
                    Text(create ? 'Create your account' : 'Welcome back',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Your properties and rent, all in one place.'),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: email,
                      enabled: !busy,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      autocorrect: false,
                      validator: InputValidation.email,
                      decoration: const InputDecoration(
                          labelText: 'Email address',
                          prefixIcon: Icon(Icons.mail_outline)),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: password,
                      enabled: !busy,
                      obscureText: _obscure,
                      enableSuggestions: false,
                      autocorrect: false,
                      autofillHints: [
                        create
                            ? AutofillHints.newPassword
                            : AutofillHints.password
                      ],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => submit(),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Enter your password.';
                        }
                        if (create && value.length < 8) {
                          return 'Use at least 8 characters.';
                        }
                        if (create && value.length > 128) {
                          return 'Use 128 characters or fewer.';
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: 'Password',
                        helperText:
                            create ? 'Use at least 8 characters.' : null,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscure ? 'Show password' : 'Hide password',
                          onPressed: busy
                              ? null
                              : () => setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                        ),
                      ),
                    ),
                    if (!create)
                      Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                              onPressed: busy ? null : _resetPassword,
                              child: const Text('Forgot password?'))),
                    const SizedBox(height: 14),
                    if (error != null)
                      Semantics(
                          liveRegion: true,
                          child: Text(error!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error))),
                    const SizedBox(height: 8),
                    SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                            onPressed: busy ? null : submit,
                            child: busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : Text(create ? 'Create account' : 'Sign in'))),
                    Center(
                        child: TextButton(
                            onPressed: busy
                                ? null
                                : () {
                                    _form.currentState?.reset();
                                    password.clear();
                                    setState(() {
                                      create = !create;
                                      error = null;
                                      _obscure = true;
                                    });
                                  },
                            child: Text(create
                                ? 'Already have an account? Sign in'
                                : 'New here? Create account'))),
                    if (supportsAppExit)
                      Center(
                          child: TextButton.icon(
                              onPressed: busy
                                  ? null
                                  : () => AppExitScope.requestExit(context),
                              icon: const Icon(Icons.exit_to_app, size: 18),
                              label: const Text('Exit app'))),
                  ]),
            )),
          ),
        ))),
      );

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }
}
