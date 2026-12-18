import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/ui/core/ui/utils/platform_messages.dart';
import 'package:subrosa_app/ui/core/ui/utils/vault_file_messages.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';
import 'package:subrosa_app/ui/settings/view_models/settings_viewmodel.dart';

/// The KeePass file: export a copy, use another file, delete it from the device. In
/// the web version the vault lives on the server: the page only downloads a copy of
/// it, or opens another vault of the account.
class VaultFileSection extends ConsumerWidget {
  const VaultFileSection({super.key});

  /// A copy of the file leaves the private storage: the master password is asked first.
  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final masterPassword = await askMasterPassword(
      context,
      confirmLabel: 'Exporter',
    );
    if (masterPassword == null || !context.mounted) {
      return;
    }

    try {
      final exported = await ref
          .read(settingsViewModelProvider)
          .exportVault(masterPassword);
      if (exported && context.mounted) {
        showAppSnackBar(context, _exportedMessage(ref));
      }
    } on InvalidMasterPasswordException {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Le mot de passe principal est incorrect.',
          isError: true,
        );
      }
    } on FileDialogException {
      if (context.mounted) {
        showAppSnackBar(context, fileDialogUnavailableMessage, isError: true);
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, 'L\'export a échoué : $error', isError: true);
      }
    }
  }

  static String _exportedMessage(WidgetRef ref) {
    if (ref.read(settingsViewModelProvider).isWeb) {
      return 'Copie du fichier téléchargée.';
    }

    return 'Copie du fichier enregistrée.';
  }

  static String _changeFileMessage(WidgetRef ref) {
    if (ref.read(settingsViewModelProvider).isWeb) {
      return openAnotherVaultOnWebMessage(
        hasUnsentChanges: ref.read(syncStateProvider).hasLocalChanges,
      );
    }

    return useAnotherFileMessage(ref.read(vaultSessionProvider).file);
  }

  Future<void> _changeFile(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: _changeFileLabel(ref),
      message: _changeFileMessage(ref),
      confirmLabel: 'Continuer',
    );
    if (!confirmed || !context.mounted) {
      return;
    }

    /* Changing file ends the biometric unlock, which asks the master password */
    final viewModel = ref.read(settingsViewModelProvider);
    final needsMasterPassword = await viewModel.changeFileNeedsMasterPassword();
    if (!needsMasterPassword) {
      await viewModel.changeFile();
      return;
    }
    if (!context.mounted) {
      return;
    }

    await _withMasterPassword(
      context,
      confirmLabel: 'Continuer',
      action: (masterPassword) =>
          viewModel.changeFile(masterPassword: masterPassword),
    );
  }

  /// Asks the master password, then runs [action] with it: a phone left unlocked for a
  /// minute must not be enough to lose the vault or its quick unlock.
  Future<void> _withMasterPassword(
    BuildContext context, {
    required String confirmLabel,
    required Future<void> Function(String masterPassword) action,
  }) async {
    final masterPassword = await askMasterPassword(
      context,
      confirmLabel: confirmLabel,
    );
    if (masterPassword == null) {
      return;
    }

    try {
      await action(masterPassword);
    } on InvalidMasterPasswordException {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Le mot de passe principal est incorrect.',
          isError: true,
        );
      }
    }
  }

  Future<void> _deleteVault(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Supprimer le coffre de cet appareil',
      message:
          'Le fichier et tous les comptes qu\'il contient seront supprimés de '
          'cet appareil. Cette action est irréversible. Exportez une copie avant si besoin.',
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) {
      return;
    }

    await _withMasterPassword(
      context,
      confirmLabel: 'Supprimer',
      action: ref.read(settingsViewModelProvider).deleteVault,
    );
  }

  static String _changeFileLabel(WidgetRef ref) {
    if (ref.read(settingsViewModelProvider).isWeb) {
      return 'Ouvrir un autre coffre';
    }

    return 'Utiliser un autre fichier';
  }

  String _locationText(VaultFileInfo? file, {required bool isWeb}) {
    if (file == null) {
      return '';
    }
    if (isWeb) {
      return 'Sur le serveur, ouvert dans ce navigateur';
    }
    if (file.isExternal) {
      return file.path;
    }

    return 'Dans le stockage privé de l\'application';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final file = ref.watch(vaultSessionProvider).file;
    final isWeb = ref.read(settingsViewModelProvider).isWeb;

    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(
            icon: Icons.folder_outlined,
            title: 'Fichier KeePass',
          ),

          Text(file?.name ?? '', style: theme.textTheme.titleSmall),
          Text(
            _locationText(file, isWeb: isWeb),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: () => _export(context, ref),
            icon: const Icon(Icons.save_alt_outlined),
            label: Text(
              isWeb
                  ? 'Télécharger une copie (.kdbx)'
                  : 'Exporter une copie du fichier',
            ),
          ),

          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: () => _changeFile(context, ref),
            icon: const Icon(Icons.swap_horiz_outlined),
            label: Text(_changeFileLabel(ref)),
          ),

          /* The vault of the web version lives on the server, not on the device */
          if (file != null && !file.isExternal && !isWeb) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => _deleteVault(context, ref),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              icon: const Icon(Icons.delete_forever_outlined),
              label: const Text('Supprimer le coffre de cet appareil'),
            ),
          ],
        ],
      ),
    );
  }
}
