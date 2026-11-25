import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/ui/auth/login/view_models/login_body_viewmodel.dart';
import 'package:subrosa_app/ui/auth/login/widgets/login_form.dart';
import 'package:subrosa_app/ui/core/ui/widgets/loading_widget.dart';
import 'package:subrosa_app/ui/core/ui/widgets/welcome_layout.dart';

/// Login to the FlorAccess account: a code is sent by email.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key, this.enableSyncAfterLogin = false});

  /// True when the login was started from the proposal of the synchronisation.
  final bool enableSyncAfterLogin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final initialEmail = ref.watch(authInitialEmailProvider);

    return WelcomeLayout(
      title: 'Mon compte',
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Un code de connexion vous sera envoyé par email. Aucun mot de passe '
            'de compte à retenir.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          initialEmail.when(
            data: (email) => LoginForm(
              initialEmail: email,
              enableSyncAfterLogin: enableSyncAfterLogin,
            ),
            loading: () => const LoadingWidget(),
            error: (_, _) => LoginForm(
              initialEmail: null,
              enableSyncAfterLogin: enableSyncAfterLogin,
            ),
          ),
        ],
      ),
    );
  }
}
