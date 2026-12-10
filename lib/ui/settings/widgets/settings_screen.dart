import 'package:flutter/material.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';
import 'package:subrosa_app/ui/settings/widgets/about_section.dart';
import 'package:subrosa_app/ui/settings/widgets/account_section.dart';
import 'package:subrosa_app/ui/settings/widgets/autofill_section.dart';
import 'package:subrosa_app/ui/settings/widgets/security_section.dart';
import 'package:subrosa_app/ui/settings/widgets/theme_section.dart';
import 'package:subrosa_app/ui/settings/widgets/vault_file_section.dart';
import 'package:subrosa_app/ui/settings/widgets/website_icons_section.dart';

/// Settings of the application.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BaseApp(
      title: 'Paramètres',
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: const [
            ThemeSection(),
            SizedBox(height: 12),
            WebsiteIconsSection(),
            SizedBox(height: 12),
            SecuritySection(),
            SizedBox(height: 12),
            AutofillSection(),
            SizedBox(height: 12),
            VaultFileSection(),
            SizedBox(height: 12),
            AccountSection(),
            SizedBox(height: 12),
            AboutSection(),
            SizedBox(height: 36),
          ],
        ),
      ),
    );
  }
}
