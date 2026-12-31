import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/ui/account/view_models/account_viewmodel.dart';
import 'package:subrosa_app/ui/account/widgets/remote_vault_adoption_dialog.dart';
import 'package:subrosa_app/ui/account/widgets/remote_vault_tile.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/loading_widget.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';

/// The vaults of the user on the server: a tap gets one on this device, and its menu
/// deletes it from the server.
class RemoteVaultsCard extends ConsumerWidget {
  const RemoteVaultsCard({super.key});

  /// Gets [vault] on this device. When the locked vault of this device holds changes it
  /// never sent to [vault], the user is warned first: they would stay in the previous
  /// file, out of the synchronisation.
  Future<void> _adopt(
    BuildContext context,
    WidgetRef ref,
    RemoteVault vault,
  ) async {
    final abandonsChanges = await ref
        .read(accountViewModelProvider)
        .adoptionWouldAbandonChanges(vault);

    /* Another tap may have opened a dialog meanwhile: a second one would cover it */
    if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) {
      return;
    }

    if (abandonsChanges) {
      final confirmed = await _confirmLossOfChanges(context, vault);
      if (!confirmed || !context.mounted) {
        return;
      }
    }

    await showRemoteVaultAdoptionDialog(context, vault);
  }

  Future<bool> _confirmLossOfChanges(BuildContext context, RemoteVault vault) {
    return showConfirmationDialog(
      context,
      title: 'Modifications non envoyées',
      message:
          'Le coffre de cet appareil contient des modifications qui n\'ont pas encore '
          'été envoyées vers « ${vault.name} ». Déverrouillez-le d\'abord : elles seront '
          'envoyées toutes seules. Si vous téléchargez maintenant, elles resteront dans '
          'l\'ancien fichier, qui ne sera plus synchronisé.',
      confirmLabel: 'Télécharger quand même',
      isDestructive: true,
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    RemoteVault vault,
  ) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Supprimer du serveur',
      message:
          '« ${vault.name} » sera supprimé du serveur. Les fichiers des appareils ne '
          'sont pas touchés. Si c\'est le coffre de cet appareil, sa synchronisation est '
          'désactivée.',
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed) {
      return;
    }

    try {
      final syncTurnedOff = await ref
          .read(accountViewModelProvider)
          .deleteRemoteVault(vault);
      ref.invalidate(remoteVaultsProvider);
      if (syncTurnedOff && context.mounted) {
        showAppSnackBar(
          context,
          'Copie du serveur supprimée : la synchronisation de ce coffre est désactivée.',
        );
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, 'La suppression a échoué.', isError: true);
      }
    }
  }

  /// Deleting the copy kept on the server waits for the master password: the list is
  /// also shown on a new device, before any vault is open, to get one. The vault this
  /// device already uses, once open, has nothing to get: it synchronises.
  Widget _buildVaultList(
    BuildContext context,
    WidgetRef ref,
    List<RemoteVault> vaults,
  ) {
    if (vaults.isEmpty) {
      return const Text('Aucun coffre sur le serveur pour le moment.');
    }

    final linkedId = ref.watch(syncStateProvider).remoteVaultId;
    final isUnlocked =
        ref.watch(vaultSessionProvider).status == VaultStatus.unlocked;

    return Column(
      spacing: 8,
      children: [
        for (final vault in vaults)
          RemoteVaultTile(
            vault: vault,
            isUsedHere: isUnlocked && vault.id == linkedId,
            onUse: () => _adopt(context, ref, vault),
            onDelete: isUnlocked ? () => _delete(context, ref, vault) : null,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vaults = ref.watch(remoteVaultsProvider);

    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            icon: Icons.cloud_outlined,
            title: 'Coffres sur le serveur',
            action: IconButton(
              tooltip: 'Actualiser',
              onPressed: () => ref.invalidate(remoteVaultsProvider),
              icon: const Icon(Icons.refresh),
            ),
          ),
          vaults.when(
            data: (vaults) => _buildVaultList(context, ref, vaults),
            loading: () => const LoadingWidget(),
            error: (_, _) => const Text('Impossible de joindre le serveur.'),
          ),
        ],
      ),
    );
  }
}
