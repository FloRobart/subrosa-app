import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/settings/sync_activation.dart';
import 'package:subrosa_app/ui/core/ui/utils/sync_messages.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/vault/view_models/sync_proposal_viewmodel.dart';
import 'package:subrosa_app/ui/vault/widgets/vault_notice_card.dart';

/// Proposes once, at the top of the vault, to find the passwords on every device of the
/// user: visible without blocking anything, and gone for good once answered. The
/// synchronisation stays available in Settings > Account and synchronisation.
class SyncProposalCard extends ConsumerStatefulWidget {
  const SyncProposalCard({super.key});

  @override
  ConsumerState<SyncProposalCard> createState() => _SyncProposalCardState();
}

class _SyncProposalCardState extends ConsumerState<SyncProposalCard> {
  bool _isAnswering = false;

  Future<void> _accept() async {
    setState(() => _isAnswering = true);
    try {
      final answer = await ref.read(syncProposalViewModelProvider).accept();
      _followAnswer(answer);
    } on Exception {
      /* The server could not list the vaults of the account: nothing was turned on */
      if (mounted) {
        showAppSnackBar(context, syncServerUnreachableMessage, isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isAnswering = false);
      }
    }
  }

  void _followAnswer(SyncProposalAnswer answer) {
    if (!mounted) {
      return;
    }

    switch (answer) {
      case SyncProposalAnswer.enabled:
        showAppSnackBar(context, syncEnabledMessage);
      case SyncProposalAnswer.needsLogin:
        context.push(AppRoutes.loginPath(enableSync: true));
      case SyncProposalAnswer.needsVaultChoice:
        showAppSnackBar(context, chooseRemoteVaultMessage);
        context.push(AppRoutes.account);
    }
  }

  Future<void> _decline() async {
    await ref.read(syncProposalViewModelProvider).decline();
    if (mounted) {
      showAppSnackBar(
        context,
        'Vous pourrez l\'activer dans Paramètres > Compte et synchronisation.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(showSyncProposalProvider)) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;

    return VaultNoticeCard(
      icon: Icons.devices_outlined,
      title: 'Synchroniser vos appareils ?',
      message:
          'Retrouvez vos mots de passe sur tous vos appareils. Le coffre est chiffré '
          'sur cet appareil avant l\'envoi : le serveur ne peut pas le lire.',
      backgroundColor: colorScheme.secondaryContainer,
      foregroundColor: colorScheme.onSecondaryContainer,
      actions: [
        TextButton(
          onPressed: _isAnswering ? null : _decline,
          child: const Text('Non merci'),
        ),
        FilledButton(
          onPressed: _isAnswering ? null : _accept,
          child: const Text('Activer'),
        ),
      ],
    );
  }
}
