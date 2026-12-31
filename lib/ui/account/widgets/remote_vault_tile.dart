import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/ui/core/themes/status_colors.dart';
import 'package:subrosa_app/ui/core/ui/utils/format_date.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';

/// A vault kept on the server. The whole card is the button which gets it on this
/// device; the vault this device already uses has nothing to get, and cannot be tapped.
class RemoteVaultTile extends StatelessWidget {
  const RemoteVaultTile({
    super.key,
    required this.vault,
    required this.isUsedHere,
    required this.onUse,
    required this.onDelete,
  });

  final RemoteVault vault;

  /// True for the vault open on this device, which synchronises with this one.
  final bool isUsedHere;

  final VoidCallback onUse;

  /// Null when the vault cannot be deleted from this device: there is no menu then.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final deleteVault = onDelete;
    final accentColor = isUsedHere
        ? StatusColors.of(context).success
        : theme.colorScheme.secondary;

    return CardContainer(
      onTap: isUsedHere ? null : onUse,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            isUsedHere ? Icons.link : Icons.cloud_download_outlined,
            color: accentColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vault.name,
                  style: theme.textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Version ${vault.version} du ${formatDate(vault.updatedAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isUsedHere
                      ? 'Déjà ouvert sur cet appareil'
                      : 'Utiliser sur cet appareil',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: accentColor,
                  ),
                ),
              ],
            ),
          ),
          if (deleteVault != null)
            _OptionsMenu(onDelete: deleteVault)
          else
            Icon(
              Icons.chevron_right,
              color: theme.colorScheme.onSurfaceVariant,
            ),
        ],
      ),
    );
  }
}

class _OptionsMenu extends StatelessWidget {
  const _OptionsMenu({required this.onDelete});

  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<void>(
      tooltip: 'Options du coffre',
      itemBuilder: (_) => [
        PopupMenuItem(
          onTap: onDelete,
          child: const Text('Supprimer du serveur'),
        ),
      ],
    );
  }
}
