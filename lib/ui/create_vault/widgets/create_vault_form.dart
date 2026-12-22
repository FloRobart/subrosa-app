import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/ui/core/ui/forms/password_field.dart';
import 'package:subrosa_app/ui/core/ui/forms/submit_button.dart';
import 'package:subrosa_app/ui/core/ui/utils/platform_messages.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/password_strength_bar.dart';
import 'package:subrosa_app/ui/create_vault/view_models/create_vault_viewmodel.dart';

/// Form asking the master password twice.
class CreateVaultForm extends ConsumerStatefulWidget {
  const CreateVaultForm({super.key});

  @override
  ConsumerState<CreateVaultForm> createState() => _CreateVaultFormState();
}

class _CreateVaultFormState extends ConsumerState<CreateVaultForm> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(createVaultViewModelProvider)
          .createVault(_passwordController.text);
    } on Argon2UnavailableException {
      if (mounted) {
        showAppSnackBar(context, argon2UnavailableMessage, isError: true);
      }
    } catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Impossible de créer le coffre : $error',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewModel = ref.read(createVaultViewModelProvider);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Choisissez un mot de passe principal. Il protège tous vos autres mots '
            'de passe et ne peut pas être récupéré en cas d\'oubli.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),

          const SizedBox(height: 20),

          PasswordField(
            controller: _passwordController,
            label: 'Mot de passe principal',
            autofocus: true,
            enabled: !_isSubmitting,
            textInputAction: TextInputAction.next,
            validator: viewModel.validatePassword,
          ),

          const SizedBox(height: 8),

          PasswordStrengthBar(password: _passwordController.text),

          const SizedBox(height: 16),

          PasswordField(
            controller: _confirmationController,
            label: 'Confirmer le mot de passe',
            enabled: !_isSubmitting,
            onSubmitted: (_) => _submit(),
            validator: (value) =>
                viewModel.validateConfirmation(_passwordController.text, value),
          ),

          const SizedBox(height: 24),

          SubmitButton(
            onPressed: _submit,
            isLoading: _isSubmitting,
            label: 'Créer le coffre',
            icon: Icons.lock_outline,
          ),
        ],
      ),
    );
  }
}
