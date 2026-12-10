import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/ui/core/settings/website_icons_activation.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/vault/view_models/website_icons_viewmodel.dart';
import 'package:subrosa_app/ui/vault/widgets/vault_notice_card.dart';

/// Proposes once, at the top of the vault, to show the icons of the websites instead of
/// the first letters. They stay off until the user says yes: each icon is asked to its
/// website, which then sees a connection from the device. The choice stays available in
/// Settings > Icônes des sites.
class WebsiteIconsProposalCard extends ConsumerWidget {
  const WebsiteIconsProposalCard({super.key});

  Future<void> _accept(WidgetRef ref) {
    return ref.read(websiteIconsActivationProvider).setEnabled(true);
  }

  Future<void> _decline(BuildContext context, WidgetRef ref) async {
    await ref.read(websiteIconsActivationProvider).declineProposal();
    if (context.mounted) {
      showAppSnackBar(
        context,
        'Vous pourrez les afficher dans Paramètres > Icônes des sites.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(showWebsiteIconsProposalProvider)) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;

    return VaultNoticeCard(
      icon: Icons.image_outlined,
      title: 'Afficher les icônes des sites ?',
      message:
          'Chaque compte peut afficher l\'icône de son site à la place de sa première '
          'lettre. SubRosa la demande directement au site, qui voit donc une connexion de '
          'cet appareil, puis la garde chiffrée ici.',
      backgroundColor: colorScheme.secondaryContainer,
      foregroundColor: colorScheme.onSecondaryContainer,
      actions: [
        TextButton(
          onPressed: () => _decline(context, ref),
          child: const Text('Non merci'),
        ),
        FilledButton(
          onPressed: () => _accept(ref),
          child: const Text('Afficher'),
        ),
      ],
    );
  }
}
