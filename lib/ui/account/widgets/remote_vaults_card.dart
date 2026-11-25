import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/account/view_models/account_viewmodel.dart';
import 'package:subrosa_app/ui/core/ui/utils/format_date.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/loading_widget.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';

/// The vaults of the user on the server: use one on this device or delete it.
class RemoteVaultsCard extends ConsumerWidget {
  const RemoteVaultsCard({super.key});

  Future<void> _adopt(BuildContext context, WidgetRef ref, RemoteVault vault) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Utiliser ce coffre',
      message: '« ${vault.name} » sera téléchargé et deviendra le coffre de cet appareil. '
          'Le fichier actuel, s\'il existe, reste sur l\'appareil.',
      confirmLabel: 'Continuer',
    );
    if (!confirmed || !context.mounted) {
      return;
    }

    final password = await showTextInputDialog(
      context,
      title: 'Mot de passe principal',
      label: 'Mot de passe principal de ce coffre',
      confirmLabel: 'Ouvrir',
      obscureText: true,
    );
    if (password == null || !context.mounted) {
      return;
    }

    try {
      await ref.read(accountViewModelProvider).adoptRemoteVault(vault, password);
      if (context.mounted) {
        showAppSnackBar(context, 'Coffre téléchargé.');
        context.go(AppRoutes.home);
      }
    } on InvalidMasterPasswordException {
      if (context.mounted) {
        showAppSnackBar(context, 'Mot de passe incorrect.', isError: true);
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, 'Le téléchargement a échoué : $error', isError: true);
      }
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, RemoteVault vault) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Supprimer du serveur',
      message: '« ${vault.name} » sera supprimé du serveur. Les fichiers des appareils ne '
          'sont pas touchés. Si c\'est le coffre de cet appareil, sa synchronisation est '
          'désactivée.',
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed) {
      return;
    }

    try {
      final syncTurnedOff = await ref.read(accountViewModelProvider).deleteRemoteVault(vault);
      ref.invalidate(remoteVaultsProvider);
      if (syncTurnedOff && context.mounted) {
        showAppSnackBar(context, 'Copie du serveur supprimée : la synchronisation de ce coffre est désactivée.');
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, 'La suppression a échoué.', isError: true);
      }
    }
  }

  /// Deleting the copy kept on the server waits for the master password: the list is
  /// also shown on a new device, before any vault is open, to download one.
  List<PopupMenuEntry<String>> _menuItems({required bool canDelete}) {
    return [
      const PopupMenuItem(value: 'adopt', child: Text('Utiliser sur cet appareil')),
      if (canDelete)
        const PopupMenuItem(value: 'delete', child: Text('Supprimer du serveur')),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final vaults = ref.watch(remoteVaultsProvider);
    final linkedId = ref.watch(syncStateProvider).remoteVaultId;
    final isUnlocked = ref.watch(vaultSessionProvider).status == VaultStatus.unlocked;

    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionTitle(icon: Icons.cloud_outlined, title: 'Coffres sur le serveur'),
              ),
              IconButton(
                tooltip: 'Actualiser',
                onPressed: () => ref.invalidate(remoteVaultsProvider),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          vaults.when(
            data: (list) => list.isEmpty
                ? const Text('Aucun coffre sur le serveur pour le moment.')
                : Column(
                    children: [
                      for (final vault in list)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            vault.id == linkedId ? Icons.link : Icons.cloud_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          title: Text(vault.name, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            'Version ${vault.version}, modifié le ${formatDate(vault.updatedAt)}'
                            '${vault.id == linkedId ? ' (cet appareil)' : ''}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'adopt') {
                                _adopt(context, ref, vault);
                                return;
                              }
                              _delete(context, ref, vault);
                            },
                            itemBuilder: (context) => _menuItems(canDelete: isUnlocked),
                          ),
                        ),
                    ],
                  ),
            loading: () => const LoadingWidget(),
            error: (_, _) => const Text('Impossible de joindre le serveur.'),
          ),
        ],
      ),
    );
  }
}
