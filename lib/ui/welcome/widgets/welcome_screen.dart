import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/utils/platform_messages.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/welcome_layout.dart';
import 'package:subrosa_app/ui/welcome/view_models/welcome_viewmodel.dart';
import 'package:subrosa_app/ui/welcome/widgets/device_vaults_list.dart';

/// First screen: create a vault, open an existing KeePass file, get one from the account
/// or open again a vault kept on this device.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _isImporting = false;

  Future<void> _importExistingVault() async {
    setState(() => _isImporting = true);
    try {
      await ref.read(welcomeViewModelProvider).importExistingVault();
    } on FileDialogException {
      if (mounted) {
        showAppSnackBar(context, fileDialogUnavailableMessage, isError: true);
      }
    } catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Impossible d\'ouvrir ce fichier.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return WelcomeLayout(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'SubRosa garde vos mots de passe dans un fichier chiffré au format '
            'KeePass. Seul votre mot de passe principal permet de l\'ouvrir.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),

          const SizedBox(height: 24),

          /* Recommended choice: a new vault in the private storage */
          ElevatedButton.icon(
            onPressed: _isImporting
                ? null
                : () => context.push(AppRoutes.createVault),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Créer mon coffre'),
          ),

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: _isImporting ? null : _importExistingVault,
            icon: const Icon(Icons.folder_open_outlined),
            label: const Text('Ouvrir un fichier KeePass existant'),
          ),

          const SizedBox(height: 12),

          TextButton.icon(
            onPressed: _isImporting
                ? null
                : () => context.push(AppRoutes.account),
            icon: const Icon(Icons.cloud_download_outlined),
            label: const Text('Récupérer mon coffre depuis mon compte'),
          ),

          DeviceVaultsList(enabled: !_isImporting),
        ],
      ),
    );
  }
}
