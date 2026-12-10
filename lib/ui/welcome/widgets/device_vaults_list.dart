import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/welcome/view_models/welcome_viewmodel.dart';

/// The vaults of the private storage that the user stopped using, to open one again.
/// Nothing is shown when there is none.
class DeviceVaultsList extends ConsumerWidget {
  const DeviceVaultsList({super.key, required this.enabled});

  /// False while another action of the welcome screen is running.
  final bool enabled;

  Future<void> _reopen(
    BuildContext context,
    WidgetRef ref,
    VaultFileInfo vault,
  ) async {
    try {
      await ref.read(welcomeViewModelProvider).reopenDeviceVault(vault);
    } on Object {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Impossible d\'ouvrir ce coffre.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vaults =
        ref.watch(deviceVaultsProvider).value ?? const <VaultFileInfo>[];
    if (vaults.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text(
          'Coffres de cet appareil',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        for (final vault in vaults)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.lock_outline),
            title: Text(vault.name, overflow: TextOverflow.ellipsis),
            trailing: TextButton(
              onPressed: enabled ? () => _reopen(context, ref, vault) : null,
              child: const Text('Ouvrir'),
            ),
          ),
      ],
    );
  }
}
