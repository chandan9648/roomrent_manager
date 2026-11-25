import 'package:flutter/material.dart';
import '../utils/user_message.dart';

class DeleteRecordButton extends StatefulWidget {
  const DeleteRecordButton(
      {super.key,
      required this.label,
      required this.name,
      required this.warning,
      required this.onDelete,
      required this.onRestore});
  final String label, name, warning;
  final Future<void> Function() onDelete, onRestore;

  @override
  State<DeleteRecordButton> createState() => _DeleteRecordButtonState();
}

class _DeleteRecordButtonState extends State<DeleteRecordButton> {
  bool _open = false;

  Future<void> _confirm() async {
    if (_open) return;
    final messenger = ScaffoldMessenger.of(context);
    final restore = widget.onRestore;
    final label = widget.label;
    setState(() => _open = true);
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _DeleteDialog(
          label: widget.label,
          name: widget.name,
          warning: widget.warning,
          onDelete: widget.onDelete),
    );
    if (mounted) setState(() => _open = false);
    // A successful delete can remove this row before the server replies.
    if (deleted == true && messenger.mounted) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(
        content: Text('$label moved to Trash.'),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              try {
                await restore();
                if (messenger.mounted) {
                  messenger.showSnackBar(
                      SnackBar(content: Text('$label restored.')));
                }
              } catch (error) {
                if (messenger.mounted) {
                  messenger.showSnackBar(
                      SnackBar(content: Text(userMessage(error))));
                }
              }
            }),
      ));
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Delete ${widget.label.toLowerCase()}: ${widget.name}',
        onPressed: _open ? null : _confirm,
        color: Theme.of(context).colorScheme.error,
        icon: const Icon(Icons.delete_outline_rounded),
      );
}

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog(
      {required this.label,
      required this.name,
      required this.warning,
      required this.onDelete});
  final String label, name, warning;
  final Future<void> Function() onDelete;
  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onDelete();
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = userMessage(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: AlertDialog(
          scrollable: true,
          icon: Icon(Icons.warning_amber_rounded,
              color: Theme.of(context).colorScheme.error, size: 36),
          title: Text('Delete ${widget.label.toLowerCase()}?'),
          content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Text(widget.warning),
                const SizedBox(height: 12),
                const Text(
                    'You can undo this or restore it later from Account > Trash.'),
                if (_error != null)
                  Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                          liveRegion: true,
                          child: Text(_error!,
                              style: TextStyle(
                                  color:
                                      Theme.of(context).colorScheme.error)))),
              ]),
          actions: [
            TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error),
              onPressed: _busy ? null : _delete,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.delete_outline_rounded),
              label: Text(_busy ? 'Deleting…' : 'Delete'),
            ),
          ],
        ),
      );
}
