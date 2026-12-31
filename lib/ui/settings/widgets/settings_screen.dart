import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';
import 'package:subrosa_app/ui/settings/view_models/settings_viewmodel.dart';
import 'package:subrosa_app/ui/settings/widgets/about_section.dart';
import 'package:subrosa_app/ui/settings/widgets/account_section.dart';
import 'package:subrosa_app/ui/settings/widgets/autofill_section.dart';
import 'package:subrosa_app/ui/settings/widgets/security_section.dart';
import 'package:subrosa_app/ui/settings/widgets/theme_section.dart';
import 'package:subrosa_app/ui/settings/widgets/vault_file_section.dart';
import 'package:subrosa_app/ui/settings/widgets/website_icons_section.dart';

/// Settings of the application.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    /* A browser cannot ask the websites for their icons: they refuse to be read
       by another page */
    final showsWebsiteIcons = !ref.read(settingsViewModelProvider).isWeb;

    return BaseApp(
      title: 'Paramètres',
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: ListView(
          padding: readablePadding(context, const EdgeInsets.all(12)),
          children: [
            const ThemeSection(),
            const SizedBox(height: 12),
            if (showsWebsiteIcons) ...[
              const WebsiteIconsSection(),
              const SizedBox(height: 12),
            ],
            const SecuritySection(),
            const SizedBox(height: 12),
            const AutofillSection(),
            const VaultFileSection(),
            const SizedBox(height: 12),
            const AccountSection(),
            const SizedBox(height: 12),
            const AboutSection(),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }
}
