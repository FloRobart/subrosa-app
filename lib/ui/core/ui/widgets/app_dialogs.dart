import 'package:flutter/material.dart';

/// Asks the user to confirm an action. Returns true when they confirm. A destructive
/// action has a warning icon: its color alone would not warn every user.
Future<bool> showConfirmationDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool isDestructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final colorScheme = Theme.of(dialogContext).colorScheme;

      return AlertDialog(
        icon: isDestructive ? const Icon(Icons.warning_amber_outlined) : null,
        iconColor: colorScheme.error,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: isDestructive
                ? FilledButton.styleFrom(
                    backgroundColor: colorScheme.error,
                    foregroundColor: colorScheme.onError,
                  )
                : null,
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );

  return confirmed ?? false;
}

/// Asks the user for a text. Returns null when they cancel.
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  required String label,
  String initialValue = '',
  String confirmLabel = 'Valider',
  bool obscureText = false,
  TextInputType? keyboardType,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _TextInputDialog(
      title: title,
      label: label,
      initialValue: initialValue,
      confirmLabel: confirmLabel,
      obscureText: obscureText,
      keyboardType: keyboardType,
    ),
  );
}

/// Asks the master password again before an action that weakens the protection of the
/// vault. Returns null when the user cancels.
Future<String?> askMasterPassword(
  BuildContext context, {
  required String confirmLabel,
}) {
  return showTextInputDialog(
    context,
    title: 'Mot de passe principal requis',
    label: 'Mot de passe principal',
    confirmLabel: confirmLabel,
    obscureText: true,
  );
}

/// Shows a short message at the bottom of the screen. An error has an icon: its color
/// alone would not tell it from the other messages to every user.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  if (!context.mounted) {
    return;
  }

  final colorScheme = Theme.of(context).colorScheme;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: isError
            ? _ErrorMessage(message: message, color: colorScheme.onError)
            : Text(message),
        backgroundColor: isError ? colorScheme.error : null,
      ),
    );
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.message, required this.color});

  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.error_outline, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Text(message, style: TextStyle(color: color)),
        ),
      ],
    );
  }
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.label,
    required this.initialValue,
    required this.confirmLabel,
    required this.obscureText,
    required this.keyboardType,
  });

  final String title;
  final String label;
  final String initialValue;
  final String confirmLabel;
  final bool obscureText;
  final TextInputType? keyboardType;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// A name is trimmed, a password never: spaces around a master password are part of
  /// it, and trimming them would make a right password look wrong.
  void _submit() {
    final typedValue = _controller.text;
    final value = widget.obscureText ? typedValue : typedValue.trim();
    if (value.isEmpty) {
      return;
    }

    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(labelText: widget.label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
