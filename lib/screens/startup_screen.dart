import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../widgets/app_brand.dart';
import '../theme/app_theme.dart';
import 'auth_gate.dart';

class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key});
  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  late Future<void> _startup;

  @override
  void initState() {
    super.initState();
    _startup = _initialize();
  }

  Future<void> _initialize() async {
    await Future.wait([
      if (Firebase.apps.isEmpty)
        Firebase.initializeApp().timeout(const Duration(seconds: 20)),
      Future<void>.delayed(const Duration(milliseconds: 1400)),
    ]);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: _startup,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              !snapshot.hasError) {
            return const AuthGate();
          }
          final failed = snapshot.hasError;
          final dark = Theme.of(context).brightness == Brightness.dark;
          return Scaffold(
            body: Stack(children: [
              Positioned.fill(
                  child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: dark
                        ? const [
                            Color(0xFF111B2D),
                            Color(0xFF172A3D),
                            Color(0xFF20203B)
                          ]
                        : const [
                            Color(0xFFFFF5E6),
                            Color(0xFFEAF8FC),
                            Color(0xFFEBEEFF)
                          ],
                  ),
                ),
                child: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: .85, end: 1),
                            duration: const Duration(milliseconds: 750),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, child) => Transform.scale(
                                scale: value,
                                child: Opacity(opacity: value, child: child)),
                            child: const AppBrand(size: 156),
                          ),
                          const SizedBox(height: 28),
                          Text('RoomRent Manager',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 29,
                                  fontWeight: FontWeight.w800,
                                  color:
                                      Theme.of(context).colorScheme.onSurface)),
                          const SizedBox(height: 10),
                          Text('Your rooms. Your rent. All in one place.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant)),
                          const SizedBox(height: 40),
                          if (failed) ...[
                            const Text(
                                'Unable to start the app. Check your connection and try again.',
                                textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                                onPressed: () =>
                                    setState(() => _startup = _initialize()),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Try again')),
                          ] else ...[
                            const SizedBox(
                                width: 26,
                                height: 26,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5)),
                            const SizedBox(height: 14),
                            Text('Getting things ready…',
                                style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontSize: 12)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              )),
              const Positioned(
                  top: 8,
                  right: 12,
                  child: SafeArea(child: ThemeToggleButton()))
            ]),
          );
        },
      );
}
