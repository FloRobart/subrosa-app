import 'package:flutter/material.dart';

/// What the user typed to confirm the deletion of the account.
class AccountDeletionConfirmation {
  const AccountDeletionConfirmation({this.masterPassword});

  /// The master password of the open vault, null when no vault is open on the device.
  final String? masterPassword;
}

/// Asks the user to confirm the deletion of the account, with the master password of the
/// open vault when [asksMasterPassword], or by typing a word otherwise (no vault open on
/// the device). Returns null when the user cancels.
Future<AccountDeletionConfirmation?> showAccountDeletionDialog(
  BuildContext context, {
  required bool asksMasterPassword,
}) {
  return showDialog<AccountDeletionConfirmation>(
    context: context,
    builder: (_) =>
        _AccountDeletionDialog(asksMasterPassword: asksMasterPassword),
  );
}

class _AccountDeletionDialog extends StatefulWidget {
  const _AccountDeletionDialog({required this.asksMasterPassword});

  final bool asksMasterPassword;

  @override
  State<_AccountDeletionDialog> createState() => _AccountDeletionDialogState();
}

class _AccountDeletionDialogState extends State<_AccountDeletionDialog> {
  /// Typed to confirm when no vault is open: a single tap must never delete the account.
  static const String _confirmationWord = 'SUPPRIMER';

  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// A password is taken as typed: spaces around a master password are part of it.
  bool get _canConfirm {
    if (widget.asksMasterPassword) {
      return _controller.text.isNotEmpty;
    }

    return _controller.text.trim().toUpperCase() == _confirmationWord;
  }

  void _confirm() {
    if (!_canConfirm) {
      return;
    }

    final masterPassword = widget.asksMasterPassword ? _controller.text : null;
    Navigator.of(
      context,
    ).pop(AccountDeletionConfirmation(masterPassword: masterPassword));
  }

  String get _fieldLabel {
    if (widget.asksMasterPassword) {
      return 'Mot de passe principal';
    }

    return 'Tapez $_confirmationWord pour confirmer';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: const Text('Supprimer mon compte'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Votre compte et tous les coffres enregistrés sur le serveur seront supprimés '
              'définitivement, pour tous vos appareils. Cette action est irréversible.',
            ),
            const SizedBox(height: 12),
            const Text(
              'Les coffres enregistrés sur cet appareil ne sont pas touchés : SubRosa continue '
              'de fonctionner sans compte.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              obscureText: widget.asksMasterPassword,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _confirm(),
              decoration: InputDecoration(labelText: _fieldLabel),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _canConfirm ? _confirm : null,
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
          ),
          child: const Text('Supprimer'),
        ),
      ],
    );
  }
}
