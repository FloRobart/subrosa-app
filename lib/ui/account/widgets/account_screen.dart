import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/account/view_models/account_viewmodel.dart';
import 'package:subrosa_app/ui/account/widgets/remote_vaults_card.dart';
import 'package:subrosa_app/ui/account/widgets/sync_status_card.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';

/// Account (FlorAccess) and synchronisation of the vault.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(accountViewModelProvider).refreshState();
    });
  }

  Future<void> _logout() async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Se déconnecter',
      message: 'La synchronisation s\'arrête jusqu\'à la prochaine connexion. Le coffre reste sur l\'appareil.',
      confirmLabel: 'Se déconnecter',
    );
    if (!confirmed) {
      return;
    }

    try {
      await ref.read(accountViewModelProvider).logout();
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Déconnexion locale effectuée, le serveur est injoignable.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authStatus = ref.watch(authNotifierProvider);
    final email = ref.read(authNotifierProvider.notifier).getEmail;
    final isAuthenticated = authStatus == AuthStatus.authenticated;
    final isUnlocked = ref.watch(vaultSessionProvider).status == VaultStatus.unlocked;

    return BaseApp(
      title: 'Compte et synchronisation',
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          CardContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle(icon: Icons.person_outline, title: 'Compte'),
                if (isAuthenticated) ...[
                  Text(email ?? 'Connecté', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout),
                    label: const Text('Se déconnecter'),
                  ),
                ] else ...[
                  Text(
                    'Un compte permet de garder une copie chiffrée de votre coffre sur '
                    'le serveur et de la retrouver sur vos autres appareils. Le serveur '
                    'ne connaît jamais votre mot de passe principal.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => context.push(AppRoutes.login),
                    icon: const Icon(Icons.login),
                    label: const Text('Se connecter ou créer un compte'),
                  ),
                ],
              ],
            ),
          ),

          if (isAuthenticated && isUnlocked) ...[
            const SizedBox(height: 12),
            const SyncStatusCard(),
          ],

          if (isAuthenticated) ...[
            const SizedBox(height: 12),
            const RemoteVaultsCard(),
          ],

          const SizedBox(height: 36),
        ],
      ),
    );
  }
}
