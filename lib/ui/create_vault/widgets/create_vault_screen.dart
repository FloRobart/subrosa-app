import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/ui/core/ui/widgets/welcome_layout.dart';
import 'package:subrosa_app/ui/create_vault/widgets/create_vault_form.dart';

/// Screen creating a new vault protected by a master password.
class CreateVaultScreen extends StatelessWidget {
  const CreateVaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return WelcomeLayout(
      title: 'Créer mon coffre',
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: const CreateVaultForm(),
    );
  }
}
