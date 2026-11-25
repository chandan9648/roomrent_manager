import 'package:flutter/material.dart';
import '../utils/user_message.dart';

/// Owns controllers until the sheet and its closing animation are unmounted.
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
  final Future<bool> Function() onSave;
  @override
  State<RentalFormSheet> createState() => _RentalFormSheetState();
}

class _RentalFormSheetState extends State<RentalFormSheet> {
  final _form = GlobalKey<FormState>();
  bool _saving = false, _dirty = false, _dialogOpen = false;

  Future<void> _requestClose() async {
    if (_saving) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Saving your record. Please wait before closing.')));
      return;
    }
    if (_dialogOpen) return;
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    _dialogOpen = true;
    final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              icon: const Icon(Icons.warning_amber_rounded),
              title: const Text('Discard unsaved changes?'),
              content:
                  const Text('The details you entered have not been saved.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Keep editing')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Discard')),
              ],
            ));
    _dialogOpen = false;
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final saved = await widget.onSave();
      if (saved && mounted && route?.isCurrent == true) navigator.pop();
    } catch (error) {
      if (mounted && route?.isCurrent == true) {
        messenger.showSnackBar(SnackBar(content: Text(userMessage(error))));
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
  Widget build(BuildContext context) => PopScope(
        canPop: !_saving && !_dirty,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _requestClose();
        },
        child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
              child: SingleChildScrollView(
                  child: Form(
                key: _form,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onChanged: () {
                  if (!_dirty) setState(() => _dirty = true);
                },
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text(widget.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800))),
                        IconButton(
                            tooltip: 'Close form',
                            onPressed: _saving ? null : _requestClose,
                            icon: const Icon(Icons.close)),
                      ]),
                      const SizedBox(height: 14),
                      AbsorbPointer(
                          absorbing: _saving,
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: widget.children)),
                      SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            onPressed: _saving ? null : _save,
                            child: _saving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : Text(widget.saveLabel),
                          )),
                    ]),
              )),
            )),
      );
}
