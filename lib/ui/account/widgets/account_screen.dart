import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/auth/auth_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/account/view_models/account_viewmodel.dart';
import 'package:subrosa_app/ui/account/widgets/account_deletion_dialog.dart';
import 'package:subrosa_app/ui/account/widgets/remote_vaults_card.dart';
import 'package:subrosa_app/ui/account/widgets/sync_status_card.dart';
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';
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
  /// True while the account is being deleted: the buttons of the account wait for it.
  bool _isDeletingAccount = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(accountViewModelProvider).refreshState();
    });
  }

  bool get _isWeb => ref.read(appModeProvider) == AppMode.web;

  /// What the logout does to the vault: the applications keep it in their file, the
  /// web version forgets it with what it did not send yet.
  String _logoutMessage() {
    if (!_isWeb) {
      return 'La synchronisation s\'arrête jusqu\'à la prochaine connexion. Le coffre reste sur l\'appareil.';
    }

    const forgotten =
        'Le coffre ouvert est fermé et oublié par ce navigateur. Il reste sur le serveur.';
    if (!ref.read(syncStateProvider).hasLocalChanges) {
      return forgotten;
    }

    return '$forgotten Attention : des modifications ne sont pas encore envoyées au '
        'serveur, elles seront perdues.';
  }

  Future<void> _logout() async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Se déconnecter',
      message: _logoutMessage(),
      confirmLabel: 'Se déconnecter',
    );
    if (!confirmed) {
      return;
    }

    try {
      await ref.read(accountViewModelProvider).logout();
    } catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Déconnexion locale effectuée, le serveur est injoignable.',
        );
      }
    }
  }

  /// Deletes the account and the vaults it keeps on the server, after the confirmation of
  /// the user: the master password of the open vault, or a typed word without vault.
  Future<void> _deleteAccount() async {
    if (_isWeb && !await _confirmLossOfWebVaults()) {
      return;
    }
    if (!mounted) {
      return;
    }

    final isUnlocked =
        ref.read(vaultSessionProvider).status == VaultStatus.unlocked;
    final confirmation = await showAccountDeletionDialog(
      context,
      asksMasterPassword: isUnlocked,
    );
    if (confirmation == null || !mounted) {
      return;
    }

    setState(() => _isDeletingAccount = true);
    try {
      await ref
          .read(accountViewModelProvider)
          .deleteAccount(masterPassword: confirmation.masterPassword);
      ref.invalidate(remoteVaultsProvider);
      if (mounted) {
        showAppSnackBar(
          context,
          _isWeb
              ? 'Compte supprimé.'
              : 'Compte supprimé. Les coffres de cet appareil sont toujours là.',
        );
      }
    } on Object catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          _accountDeletionErrorMessage(error),
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDeletingAccount = false);
      }
    }
  }

  /// In the web version, the vaults only exist on the server: the user is reminded to
  /// download a copy of each one to keep, before they are gone for good.
  Future<bool> _confirmLossOfWebVaults() {
    return showConfirmationDialog(
      context,
      title: 'Supprimer mon compte',
      message:
          'Vos coffres ne sont gardés que sur le serveur : ils seront perdus avec votre '
          'compte. Téléchargez d\'abord une copie de chaque coffre à garder, depuis les '
          'paramètres (« Télécharger une copie »).',
      confirmLabel: 'Continuer',
      isDestructive: true,
    );
  }

  /// What failed, and whether something was deleted: the vaults of the server go first.
  static String _accountDeletionErrorMessage(Object error) {
    return switch (error) {
      InvalidMasterPasswordException() =>
        'Mot de passe incorrect : rien n\'a été supprimé.',
      AccountDeletionException() =>
        'Vos coffres ont été supprimés du serveur, mais pas votre compte : réessayez.',
      SyncOfflineException() =>
        'Le serveur est injoignable : rien n\'a été supprimé. Réessayez plus tard.',
      SyncServerBusyException() =>
        'Le serveur est occupé : rien n\'a été supprimé. Réessayez dans quelques instants.',
      SyncNotLoggedInException() =>
        'Votre session a expiré : reconnectez-vous, puis recommencez.',
      _ => 'La suppression a échoué : réessayez plus tard.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authStatus = ref.watch(authNotifierProvider);
    final email = ref.read(authNotifierProvider.notifier).getEmail;
    final isAuthenticated = authStatus == AuthStatus.authenticated;
    final isUnlocked =
        ref.watch(vaultSessionProvider).status == VaultStatus.unlocked;

    /* Not context.canPop(), which is also true while a dialog is open: a screen built
       again behind a dialog would lose its way back */
    final hasNoPreviousScreen = ModalRoute.of(context)?.isFirst ?? false;

    return BaseApp(
      title: 'Compte et synchronisation',
      /* Reached after the login, the screen has no previous one: the way back leads to
         the vault, or to the screen the state of the vault calls for */
      leading: hasNoPreviousScreen
          ? BackButton(onPressed: () => context.go(AppRoutes.home))
          : null,
      body: ListView(
        padding: readablePadding(context, const EdgeInsets.all(12)),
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
                    onPressed: _isDeletingAccount ? null : _logout,
                    icon: const Icon(Icons.logout),
                    label: const Text('Se déconnecter'),
                  ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: _isDeletingAccount ? null : _deleteAccount,
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: const Text('Supprimer mon compte'),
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

          /* The web version lists the vaults of the account on a screen of their own,
             shown while no vault is open in the page */
          if (isAuthenticated && !_isWeb) ...[
            const SizedBox(height: 12),
            const RemoteVaultsCard(),
          ],

          const SizedBox(height: 36),
        ],
      ),
    );
  }
}
