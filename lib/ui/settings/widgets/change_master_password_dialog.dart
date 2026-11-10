import 'package:flutter/material.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/ui/core/ui/forms/password_field.dart';
import 'package:subrosa_app/ui/core/ui/widgets/password_strength_bar.dart';

/// The passwords typed in [ChangeMasterPasswordDialog].
class MasterPasswordChange {
  const MasterPasswordChange({required this.currentPassword, required this.newPassword});

  final String currentPassword;
  final String newPassword;
}

/// Asks the current master password and the new one twice.
Future<MasterPasswordChange?> showChangeMasterPasswordDialog(BuildContext context) {
  return showDialog<MasterPasswordChange>(
    context: context,
    builder: (_) => const ChangeMasterPasswordDialog(),
  );
}

class ChangeMasterPasswordDialog extends StatefulWidget {
  const ChangeMasterPasswordDialog({super.key});

  @override
  State<ChangeMasterPasswordDialog> createState() => _ChangeMasterPasswordDialogState();
}

class _ChangeMasterPasswordDialogState extends State<ChangeMasterPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _newController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  void _submit() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    Navigator.of(context).pop(
      MasterPasswordChange(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Changer le mot de passe principal'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PasswordField(
                controller: _currentController,
                label: 'Mot de passe actuel',
                autofocus: true,
                textInputAction: TextInputAction.next,
                validator: (value) =>
                    (value?.isEmpty ?? true) ? 'Ce champ est obligatoire' : null,
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _newController,
                label: 'Nouveau mot de passe',
                textInputAction: TextInputAction.next,
                validator: (value) => (value?.length ?? 0) < Constantes.minMasterPasswordLength
                    ? 'Au moins ${Constantes.minMasterPasswordLength} caractères'
                    : null,
              ),
              const SizedBox(height: 8),
              PasswordStrengthBar(password: _newController.text),
              const SizedBox(height: 16),
              PasswordField(
                controller: _confirmationController,
                label: 'Confirmer le nouveau mot de passe',
                onSubmitted: (_) => _submit(),
                validator: (value) =>
                    value != _newController.text ? 'Les deux mots de passe sont différents' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Changer')),
      ],
    );
  }
}
