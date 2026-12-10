import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/sync/remote_version_check_notifier.dart';
import 'package:subrosa_app/domain/models/sync/remote_version_check.dart';
import 'package:subrosa_app/ui/core/themes/theme.dart';

/// Tells, before the master password is typed, whether the vault of this device is up
/// to date with the other devices of the user. Nothing is shown while the
/// synchronisation is off.
class RemoteVersionStatus extends ConsumerWidget {
  const RemoteVersionStatus({super.key});

  /// The icon and the message of [check], null when there is nothing to say.
  static ({Widget icon, String message})? _describe(RemoteVersionCheck check) {
    return switch (check) {
      RemoteVersionCheck.notChecked => null,
      RemoteVersionCheck.checking => (
        icon: const SizedBox.square(
          dimension: 14,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        message: 'Recherche des modifications de vos autres appareils…',
      ),
      RemoteVersionCheck.upToDate => (
        icon: const Icon(
          Icons.cloud_done_outlined,
          size: 16,
          color: AppTheme.successColor,
        ),
        message: 'À jour avec vos autres appareils',
      ),
      RemoteVersionCheck.newerVersionDownloaded => (
        icon: const Icon(
          Icons.cloud_download_outlined,
          size: 16,
          color: AppTheme.infoColor,
        ),
        message:
            'Modifications de vos autres appareils récupérées : elles s\'ajoutent au déverrouillage',
      ),
      RemoteVersionCheck.failed => (
        icon: const Icon(
          Icons.cloud_off_outlined,
          size: 16,
          color: AppTheme.warningColor,
        ),
        message: 'Impossible de vérifier vos autres appareils pour le moment',
      ),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final description = _describe(ref.watch(remoteVersionCheckProvider));
    if (description == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          description.icon,
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              description.message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
