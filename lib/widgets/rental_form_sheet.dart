import 'package:flutter/material.dart';

/// Owns [controllers] until the sheet and its closing animation are unmounted.
class RentalFormSheet extends StatefulWidget {
  const RentalFormSheet({
    super.key,
    required this.title,
    required this.controllers,
    required this.children,
    required this.saveLabel,
    required this.onSave,
  });

  final String title;
  final List<TextEditingController> controllers;
  final List<Widget> children;
  final String saveLabel;

  /// Returns false when validation fails and the form should remain open.
  final Future<bool> Function() onSave;

  @override
  State<RentalFormSheet> createState() => _RentalFormSheetState();
}

class _RentalFormSheetState extends State<RentalFormSheet> {
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      final saved = await widget.onSave();
      // A dismissed sheet can remain mounted during its closing animation.
      if (saved && mounted && route?.isCurrent == true) {
        navigator.pop();
      }
    } catch (error) {
      if (mounted && route?.isCurrent == true) {
        messenger.showSnackBar(
          SnackBar(content: Text('Could not save: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF172554),
                ),
              ),
              const SizedBox(height: 18),
              ...widget.children,
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(widget.saveLabel),
                ),
              ),
            ],
          ),
        ),
      );
}
