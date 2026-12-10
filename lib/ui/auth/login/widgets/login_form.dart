import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/auth/login/view_models/login_body_viewmodel.dart';
import 'package:subrosa_app/ui/core/ui/utils/platform_messages.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';

/// Email form of the login.
class LoginForm extends ConsumerStatefulWidget {
  const LoginForm({
    super.key,
    required this.initialEmail,
    this.enableSyncAfterLogin = false,
  });

  final String? initialEmail;

  /// Passed on to the code entry, which turns the synchronisation on once logged in.
  final bool enableSyncAfterLogin;

  @override
  ConsumerState<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends ConsumerState<LoginForm> {
  late final TextEditingController _emailController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submitLoginRequest() async {
    if (_isSubmitting) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final success = await ref
          .read(loginBodyViewModelProvider)
          .loginRequest(_emailController.text.trim());
      if (!mounted) {
        return;
      }

      if (!success) {
        showAppSnackBar(
          context,
          'Échec de la connexion. Veuillez réessayer.',
          isError: true,
        );
        return;
      }
      context.push(
        AppRoutes.codeEntryPath(enableSync: widget.enableSyncAfterLogin),
      );
    } on SecureStorageUnavailableException {
      /* Linux without a keyring: the account cannot be used, the vault still can */
      if (mounted) {
        showAppSnackBar(
          context,
          secureStorageUnavailableMessage,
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _emailController,
          enabled: !_isSubmitting,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: _isSubmitting ? null : (_) => _submitLoginRequest(),
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(
            labelText: 'Email',
            hintText: 'Entrez votre adresse email',
            prefixIcon: Icon(Icons.mail),
          ),
        ),

        const SizedBox(height: 16),

        ElevatedButton(
          onPressed: _isSubmitting ? null : _submitLoginRequest,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              : const Text('Se connecter / S\'inscrire'),
        ),
      ],
    );
  }
}
