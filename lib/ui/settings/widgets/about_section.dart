import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/config/legal_links.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/utils/external_link_opener.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';

/// Advanced settings link, then the identity of the application: version, licence and
/// the public links (privacy policy, source code, text of the licence).
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_AdvancedSettingsCard(), SizedBox(height: 12), _AboutCard()],
    );
  }
}

/*==========*/
/* ADVANCED */
/*==========*/
/// Link to the KeePass options (key derivation and encryption of the file).
class _AdvancedSettingsCard extends StatelessWidget {
  const _AdvancedSettingsCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(icon: Icons.tune_outlined, title: 'Avancé'),
          Text(
            'Chiffrement et dérivation de clé du fichier KeePass. Les valeurs par '
            'défaut conviennent à la plupart des utilisateurs.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context.push(AppRoutes.advancedSettings),
            icon: const Icon(Icons.settings_applications_outlined),
            label: const Text('Options avancées de KeePass'),
          ),
        ],
      ),
    );
  }
}

/*=======*/
/* ABOUT */
/*=======*/
/// Version, licence and public links of the application. The links open in the browser.
class _AboutCard extends ConsumerWidget {
  const _AboutCard();

  Future<void> _openLink(
    BuildContext context,
    WidgetRef ref,
    String url,
  ) async {
    final opened = await ref
        .read(externalLinkOpenerProvider)
        .open(Uri.parse(url));
    if (!opened && context.mounted) {
      showAppSnackBar(
        context,
        'Aucune application ne peut ouvrir ce lien.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(icon: Icons.info_outline, title: 'À propos'),
          Text(
            'Version ${AppConfig.appVersion}',
            style: theme.textTheme.titleSmall,
          ),
          Text(
            'Logiciel libre, sous licence ${LegalLinks.licenseName}.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          _ExternalLinkTile(
            icon: Icons.privacy_tip_outlined,
            label: 'Politique de confidentialité',
            onTap: () => _openLink(context, ref, LegalLinks.privacyPolicyUrl),
          ),
          _ExternalLinkTile(
            icon: Icons.code,
            label: 'Code source',
            onTap: () => _openLink(context, ref, LegalLinks.sourceCodeUrl),
          ),
          _ExternalLinkTile(
            icon: Icons.gavel_outlined,
            label: 'Texte de la licence',
            onTap: () => _openLink(context, ref, LegalLinks.licenseTextUrl),
          ),
        ],
      ),
    );
  }
}

/// A row that opens a web page outside of the application.
class _ExternalLinkTile extends StatelessWidget {
  const _ExternalLinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(label),
      trailing: const Icon(Icons.open_in_new, size: 18),
      onTap: onTap,
    );
  }
}
