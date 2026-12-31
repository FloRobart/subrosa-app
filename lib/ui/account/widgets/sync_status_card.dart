import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/ui/account/view_models/account_viewmodel.dart';
import 'package:subrosa_app/ui/account/widgets/password_choice_dialog.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';
import 'package:subrosa_app/ui/core/themes/status_colors.dart';
import 'package:subrosa_app/ui/core/ui/utils/format_date.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';

/// State of the synchronisation of the open vault, with the manual actions.
class SyncStatusCard extends ConsumerWidget {
  const SyncStatusCard({super.key});

  String _statusLabel(SyncState state) {
    switch (state.status) {
      case SyncStatus.disabled:
        return 'Désactivée';
      case SyncStatus.idle:
        return state.hasLocalChanges ? 'Modifications à envoyer' : 'À jour';
      case SyncStatus.syncing:
        return 'Synchronisation en cours…';
      case SyncStatus.offline:
        return 'Serveur injoignable, nouvel essai à la prochaine modification ou au retour dans l\'application';
      case SyncStatus.serverBusy:
        return state.errorMessage ??
            'Serveur occupé, nouvel essai dans quelques instants';
      case SyncStatus.needsLogin:
        return 'Session terminée : reconnectez-vous pour reprendre la synchronisation';
      case SyncStatus.needsRemotePassword:
        return 'Le fichier du serveur a un autre mot de passe principal';
      case SyncStatus.needsVaultChoice:
        return 'Ce coffre n\'est relié à aucun coffre du serveur';
      case SyncStatus.error:
        return state.errorMessage ?? 'Erreur';
    }
  }

  Color _statusColor(BuildContext context, SyncStatus status) {
    switch (status) {
      case SyncStatus.idle:
        return StatusColors.of(context).success;
      case SyncStatus.syncing:
        return StatusColors.of(context).info;
      case SyncStatus.offline:
      case SyncStatus.serverBusy:
      case SyncStatus.needsLogin:
      case SyncStatus.needsRemotePassword:
      case SyncStatus.needsVaultChoice:
        return StatusColors.of(context).warning;
      case SyncStatus.error:
        return Theme.of(context).colorScheme.error;
      case SyncStatus.disabled:
        return Theme.of(context).colorScheme.outline;
    }
  }

  String _outcomeMessage(SyncOutcome outcome) {
    switch (outcome) {
      case SyncOutcome.created:
        return 'Coffre envoyé sur le serveur.';
      case SyncOutcome.uploaded:
        return 'Modifications envoyées.';
      case SyncOutcome.downloaded:
        return 'Modifications de vos autres appareils récupérées.';
      case SyncOutcome.merged:
        return 'Modifications fusionnées avec le serveur.';
      case SyncOutcome.upToDate:
        return 'Déjà à jour.';
      case SyncOutcome.skipped:
        return 'Synchronisation non effectuée.';
    }
  }

  Future<void> _synchronize(
    BuildContext context,
    WidgetRef ref, {
    String? remotePassword,
    bool? keepRemotePassword,
  }) async {
    try {
      final outcome = await ref
          .read(accountViewModelProvider)
          .synchronize(
            remotePassword: remotePassword,
            keepRemotePassword: keepRemotePassword,
          );
      if (context.mounted) {
        showAppSnackBar(context, _outcomeMessage(outcome));
      }
    } on SyncRemotePasswordException {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Le fichier du serveur est protégé par un autre mot de passe.',
          isError: true,
        );
      }
    } on SyncPasswordChoiceException catch (choice) {
      if (context.mounted && remotePassword != null) {
        await _askPasswordChoice(context, ref, remotePassword, choice);
      }
    }
  }

  /// Both passwords are known: the user chooses the one the merged vault keeps.
  Future<void> _askPasswordChoice(
    BuildContext context,
    WidgetRef ref,
    String remotePassword,
    SyncPasswordChoiceException choice,
  ) async {
    final keepRemotePassword = await showPasswordChoiceDialog(context, choice);
    if (keepRemotePassword == null || !context.mounted) {
      return;
    }

    await _synchronize(
      context,
      ref,
      remotePassword: remotePassword,
      keepRemotePassword: keepRemotePassword,
    );
    if (keepRemotePassword && context.mounted) {
      _showKeptPassword(context, ref, remotePassword);
    }
  }

  /// Tells which master password the vault kept, read from the vault itself: the
  /// synchronisation may have stopped (server out of reach, conflicts) before the
  /// password of the server was applied, or after.
  void _showKeptPassword(
    BuildContext context,
    WidgetRef ref,
    String remotePassword,
  ) {
    final opensWithRemotePassword = ref
        .read(accountViewModelProvider)
        .vaultOpensWith(remotePassword);
    if (opensWithRemotePassword == null) {
      return;
    }

    if (opensWithRemotePassword) {
      showAppSnackBar(
        context,
        'Ce coffre s\'ouvre désormais avec le mot de passe du serveur.',
      );
      return;
    }

    showAppSnackBar(
      context,
      'La synchronisation n\'a pas abouti : ce coffre s\'ouvre toujours avec son mot de '
      'passe actuel.',
      isError: true,
    );
  }

  Future<void> _askRemotePassword(BuildContext context, WidgetRef ref) async {
    final password = await showTextInputDialog(
      context,
      title: 'Mot de passe du fichier distant',
      label: 'Mot de passe principal du serveur',
      confirmLabel: 'Synchroniser',
      obscureText: true,
    );
    if (password != null && context.mounted) {
      await _synchronize(context, ref, remotePassword: password);
    }
  }

  /// The account keeps vaults on the server and this one is linked to none: the user
  /// chose to send it as one more vault.
  Future<void> _sendAsNewVault(BuildContext context, WidgetRef ref) async {
    final outcome = await ref
        .read(accountViewModelProvider)
        .sendAsNewRemoteVault();
    ref.invalidate(remoteVaultsProvider);
    if (context.mounted) {
      showAppSnackBar(context, _outcomeMessage(outcome));
    }
  }

  Future<void> _unlink(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Dissocier du serveur',
      message:
          'Le coffre de cet appareil ne sera plus synchronisé avec le fichier du '
          'serveur. Rien n\'est supprimé : vous pourrez ensuite l\'envoyer comme nouveau '
          'coffre, ou utiliser un coffre du serveur sur cet appareil.',
      confirmLabel: 'Dissocier',
    );
    if (confirmed) {
      await ref.read(accountViewModelProvider).unlinkRemoteVault();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(syncStateProvider);

    /* The vault of the web version only outlives its page on the server: its
       synchronisation can be neither turned off nor unlinked */
    final canStopSynchronising = ref.read(appModeProvider) != AppMode.web;
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final isSyncing = state.status == SyncStatus.syncing;

    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(
            icon: Icons.sync_outlined,
            title: 'Synchronisation',
          ),

          if (canStopSynchronising)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Synchroniser ce coffre'),
              subtitle: const Text(
                'Le fichier chiffré est envoyé après chaque modification, et les modifications '
                'de vos autres appareils sont récupérées à chaque ouverture',
              ),
              value: settings.syncEnabled,
              onChanged: (enabled) =>
                  ref.read(accountViewModelProvider).setSyncEnabled(enabled),
            ),

          if (settings.syncEnabled) ...[
            Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 12,
                  color: _statusColor(context, state.status),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(_statusLabel(state))),
              ],
            ),
            if (state.lastSyncAt != null)
              Text(
                'Dernière synchronisation : ${formatDate(state.lastSyncAt!)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: isSyncing ? null : () => _synchronize(context, ref),
              icon: const Icon(Icons.sync),
              label: const Text('Synchroniser maintenant'),
            ),

            if (state.status == SyncStatus.needsRemotePassword) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _askRemotePassword(context, ref),
                icon: const Icon(Icons.key_outlined),
                label: const Text('Saisir le mot de passe du fichier distant'),
              ),
            ],

            if (state.status == SyncStatus.needsVaultChoice) ...[
              const SizedBox(height: 8),
              Text(
                'Votre compte a déjà des coffres sur le serveur. Pour retrouver celui de vos '
                'autres appareils, choisissez « Utiliser sur cet appareil » dans la liste '
                'ci-dessous. Si ce coffre-ci est différent, envoyez-le comme nouveau coffre.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: isSyncing
                    ? null
                    : () => _sendAsNewVault(context, ref),
                icon: const Icon(Icons.cloud_upload_outlined),
                label: const Text('Envoyer ce coffre comme nouveau coffre'),
              ),
            ],

            if (canStopSynchronising && state.remoteVaultId != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => _unlink(context, ref),
                icon: const Icon(Icons.link_off),
                label: const Text('Dissocier du serveur'),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
