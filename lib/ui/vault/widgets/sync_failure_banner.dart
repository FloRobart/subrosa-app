import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/themes/status_colors.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/vault/view_models/sync_failure_banner_viewmodel.dart';
import 'package:subrosa_app/ui/vault/widgets/vault_notice_card.dart';

/// Tells, at the top of the vault, that the synchronisation stopped until the user
/// acts, and leads to where it is solved: the login once the session ended by itself,
/// the account screen otherwise. Without it, the changes stopped reaching the other
/// devices without the user knowing.
class SyncFailureBanner extends ConsumerWidget {
  const SyncFailureBanner({super.key});

  /// The title and the message of [failure].
  static ({String title, String message}) _describe(SyncState failure) {
    return switch (failure.status) {
      SyncStatus.needsLogin => (
        title: 'Reconnexion nécessaire',
        message:
            'Votre session a expiré ou a été fermée depuis un autre appareil : '
            'vos modifications ne sont plus synchronisées. Reconnectez-vous pour reprendre.',
      ),
      SyncStatus.needsRemotePassword => (
        title: 'Synchronisation en attente',
        message:
            'Le coffre du serveur a un autre mot de passe principal, sans doute changé '
            'sur un autre appareil. Saisissez-le pour reprendre la synchronisation.',
      ),
      SyncStatus.needsVaultChoice => (
        title: 'Synchronisation en attente',
        message:
            'Votre compte a déjà des coffres sur le serveur, mais aucun n\'est relié à '
            'celui-ci. Choisissez de l\'envoyer comme nouveau coffre, ou d\'utiliser un coffre '
            'du serveur sur cet appareil.',
      ),
      _ => (
        title: 'Synchronisation arrêtée',
        message:
            failure.errorMessage ?? 'Une erreur empêche la synchronisation.',
      ),
    };
  }

  /// An error is red, an action expected from the user orange, like in the account
  /// screen.
  static Color _accentColorOf(BuildContext context, SyncState failure) {
    if (failure.status == SyncStatus.error) {
      return Theme.of(context).colorScheme.error;
    }

    return StatusColors.of(context).warning;
  }

  Future<void> _stayLoggedOut(BuildContext context, WidgetRef ref) async {
    await ref.read(syncFailureBannerProvider.notifier).stayLoggedOut();
    if (context.mounted) {
      showAppSnackBar(
        context,
        'La synchronisation reprendra à votre prochaine connexion.',
      );
    }
  }

  List<Widget> _buildActions(
    BuildContext context,
    WidgetRef ref,
    SyncState failure,
  ) {
    if (failure.status != SyncStatus.needsLogin) {
      return [
        FilledButton(
          onPressed: () => context.push(AppRoutes.account),
          child: const Text('Résoudre'),
        ),
      ];
    }

    return [
      TextButton(
        onPressed: () => _stayLoggedOut(context, ref),
        child: const Text('Rester déconnecté'),
      ),
      FilledButton(
        onPressed: () => context.push(AppRoutes.login),
        child: const Text('Se connecter'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final failure = ref.watch(syncFailureBannerProvider);
    if (failure == null) {
      return const SizedBox.shrink();
    }

    final description = _describe(failure);

    return VaultNoticeCard(
      icon: Icons.sync_problem_outlined,
      title: description.title,
      message: description.message,
      accentColor: _accentColorOf(context, failure),
      actions: _buildActions(context, ref, failure),
    );
  }
}
