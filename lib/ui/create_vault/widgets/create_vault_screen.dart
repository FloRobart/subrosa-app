import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/widgets/welcome_layout.dart';
import 'package:subrosa_app/ui/create_vault/widgets/create_vault_form.dart';

/// Screen creating a new vault protected by a master password.
class CreateVaultScreen extends StatelessWidget {
  const CreateVaultScreen({super.key});

  /// Back to the previous screen. After a reload of the web page there is none: the
  /// router then leads to the screen the state of the vault calls for.
  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }

    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return WelcomeLayout(
      title: 'Créer mon coffre',
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: BackButton(onPressed: () => _goBack(context)),
      ),
      body: const CreateVaultForm(),
    );
  }
}
