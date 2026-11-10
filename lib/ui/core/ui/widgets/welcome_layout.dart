import 'package:flutter/material.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_logo.dart';

/// Layout of the screens shown before the vault is open: a centered card with the logo.
class WelcomeLayout extends StatelessWidget {
  const WelcomeLayout({
    super.key,
    required this.body,
    this.title,
    this.appBar,
  });

  final Widget body;
  final String? title;
  final PreferredSizeWidget? appBar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: appBar,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colorScheme.primary.withValues(alpha: 0.15),
              colorScheme.surface,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Card(
                  elevation: 6,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const AppLogo(),
                        const SizedBox(height: 16),
                        Text(
                          title ?? 'Bienvenue sur ${AppConfig.appName}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 20),
                        body,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
