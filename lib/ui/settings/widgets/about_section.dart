import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';

/// Advanced settings link and version of the application.
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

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
          const SizedBox(height: 16),
          Center(
            child: Text(
              '${AppConfig.appName} version ${AppConfig.appVersion}',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
