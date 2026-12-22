import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/utils/format_date.dart';
import 'package:subrosa_app/ui/core/ui/utils/platform_messages.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/loading_widget.dart';
import 'package:subrosa_app/ui/core/ui/widgets/welcome_layout.dart';
import 'package:subrosa_app/ui/vaults/view_models/vaults_viewmodel.dart';

/// The vaults of the account, in the web version: open one, create one, or send a
/// KeePass file as a new one. Shown once logged in, while no vault is open in the page.
class VaultsScreen extends ConsumerStatefulWidget {
  const VaultsScreen({super.key});

  @override
  ConsumerState<VaultsScreen> createState() => _VaultsScreenState();
}

class _VaultsScreenState extends ConsumerState<VaultsScreen> {
  /// True while a vault is downloaded and unlocked, or a file imported: the other
  /// actions wait for it.
  bool _isBusy = false;

  Future<void> _open(RemoteVault vault) async {
    final masterPassword = await showTextInputDialog(
      context,
      title: vault.name,
      label: 'Mot de passe principal',
      confirmLabel: 'Ouvrir',
      obscureText: true,
    );
    if (masterPassword == null || !mounted) {
      return;
    }

    /* Once unlocked, the router leaves this screen for the vault */
    await _whileBusy(
      () => ref.read(vaultsViewModelProvider).openVault(vault, masterPassword),
    );
  }

  /// Once the file is chosen, the router shows the unlock screen.
  Future<void> _import() async {
    await _whileBusy(() => ref.read(vaultsViewModelProvider).importVault());
  }

  Future<void> _logout() async {
    try {
      await ref.read(vaultsViewModelProvider).logout();
    } catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Déconnexion locale effectuée, le serveur est injoignable.',
        );
      }
    }
  }

  Future<void> _whileBusy(Future<void> Function() action) async {
    setState(() => _isBusy = true);
    try {
      await action();
    } on Object catch (error) {
      if (mounted) {
        showAppSnackBar(context, _errorMessageOf(error), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  static String _errorMessageOf(Object error) {
    return switch (error) {
      InvalidMasterPasswordException() => 'Mot de passe incorrect.',
      Argon2UnavailableException() => argon2UnavailableMessage,
      FileDialogException() =>
        'Le navigateur n\'a pas pu ouvrir le sélecteur de fichiers.',
      _ => 'L\'ouverture a échoué. ${SyncUseCase.errorMessageOf(error)}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return WelcomeLayout(
      title: 'Vos coffres',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Le coffre choisi est téléchargé chiffré, puis déverrouillé dans ce navigateur : '
            'le serveur ne voit jamais votre mot de passe principal. Rien n\'est gardé '
            'dans le navigateur après la fermeture de la page.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),

          const SizedBox(height: 16),

          if (_isBusy)
            const LoadingWidget(message: 'Ouverture du coffre…')
          else
            _VaultList(onOpen: _open),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: _isBusy
                ? null
                : () => context.push(AppRoutes.createVault),
            icon: const Icon(Icons.add),
            label: const Text('Créer un coffre'),
          ),

          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: _isBusy ? null : _import,
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Envoyer un fichier KeePass (.kdbx)'),
          ),

          const SizedBox(height: 8),

          TextButton.icon(
            onPressed: _isBusy ? null : _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }
}

/// The vaults of the account, each opened with a tap.
class _VaultList extends ConsumerWidget {
  const _VaultList({required this.onOpen});

  final void Function(RemoteVault vault) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountVaults = ref.watch(accountVaultsProvider);

    return accountVaults.when(
      data: (account) {
        if (account.vaults.isEmpty) {
          return const Text(
            'Aucun coffre sur votre compte pour le moment : créez-en un, ou envoyez un '
            'fichier KeePass existant.',
            textAlign: TextAlign.center,
          );
        }

        return Column(
          children: [
            for (final vault in account.vaults)
              _VaultTile(
                vault: vault,
                isOpenedLast: vault.id == account.lastOpenedId,
                onTap: () => onOpen(vault),
              ),
          ],
        );
      },
      loading: () => const LoadingWidget(),
      error: (_, _) => Column(
        children: [
          const Text('Impossible de joindre le serveur.'),
          TextButton.icon(
            onPressed: () => ref.invalidate(accountVaultsProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

class _VaultTile extends StatelessWidget {
  const _VaultTile({
    required this.vault,
    required this.isOpenedLast,
    required this.onTap,
  });

  final RemoteVault vault;
  final bool isOpenedLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final openedLastLabel = isOpenedLast ? ' · ouvert en dernier ici' : '';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        Icons.lock_outline,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(vault.name, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        'Modifié le ${formatDate(vault.updatedAt)}$openedLastLabel',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
