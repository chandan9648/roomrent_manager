import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

bool get supportsAppExit =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

class AppExitScope extends StatefulWidget {
  const AppExitScope({super.key, required this.child});
  final Widget child;

  static Future<void> requestExit(BuildContext context) async {
    await context.findAncestorStateOfType<_AppExitScopeState>()?._confirmExit();
  }

  @override
  State<AppExitScope> createState() => _AppExitScopeState();
}

class _AppExitScopeState extends State<AppExitScope> {
  bool _dialogOpen = false;

  Future<void> _confirmExit() async {
    if (_dialogOpen || !supportsAppExit) return;
    _dialogOpen = true;
    try {
      final exit = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded,
              size: 38, color: Color(0xFFE49A22)),
          title: const Text('Exit RoomRent Manager?'),
          content: const Text(
              'Any unsaved changes will be lost. Saved records will remain in your account. Are you sure you want to exit?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Stay')),
            FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFD94B55)),
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.exit_to_app),
                label: const Text('Exit app')),
          ],
        ),
      );
      if (exit == true && mounted) await SystemNavigator.pop();
    } finally {
      _dialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !supportsAppExit,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _confirmExit();
        },
        child: widget.child,
      );
}
