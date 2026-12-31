import 'package:flutter/material.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_logo.dart';

/// Layout of the screens shown before the vault is open: a centered card with the logo.
class WelcomeLayout extends StatelessWidget {
  const WelcomeLayout({super.key, required this.body, this.title, this.appBar});

  final Widget body;
  final String? title;
  final PreferredSizeWidget? appBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const AppLogo(),
                      const SizedBox(height: 16),
                      Text(
                        title ?? 'Bienvenue sur ${AppConfig.appName}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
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
    );
  }
}
