import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/ui/core/settings/website_icons_activation.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';
import 'package:subrosa_app/ui/vault/view_models/website_icons_viewmodel.dart';

/// Shows the icons of the websites in the avatars of the accounts, or the first letters.
class WebsiteIconsSection extends ConsumerWidget {
  const WebsiteIconsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(websiteIconsEnabledProvider);

    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(
            icon: Icons.image_outlined,
            title: 'Icônes des sites',
          ),

          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Afficher les icônes des sites'),
            subtitle: const Text(
              'À la place de la première lettre de chaque compte. SubRosa demande chaque '
              'icône directement au site du compte, sans autre serveur, et la garde '
              'chiffrée sur cet appareil. Les désactiver efface les icônes gardées.',
            ),
            value: enabled,
            onChanged: (enable) =>
                ref.read(websiteIconsActivationProvider).setEnabled(enable),
          ),
        ],
      ),
    );
  }
}
