import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/config/app_mode.dart';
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
    final isWeb = ref.read(appModeProvider) == AppMode.web;

    /* The web version starts on this screen: there is no screen to go back to */
    return WelcomeLayout(
      title: isWeb ? null : 'Mon compte',
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leading: context.canPop()
            ? BackButton(onPressed: () => context.pop())
            : null,
      ),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isWeb) ...[
            Text(
              'Connectez-vous pour retrouver vos coffres. Ils restent chiffrés sur le '
              'serveur et ne se déverrouillent que dans ce navigateur, avec votre mot de '
              'passe principal.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
          ],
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
