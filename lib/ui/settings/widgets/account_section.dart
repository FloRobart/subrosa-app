import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';

/// Summary of the account and of the synchronisation, with a link to the account screen.
class AccountSection extends ConsumerWidget {
  const AccountSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authStatus = ref.watch(authNotifierProvider);
    final email = ref.read(authNotifierProvider.notifier).getEmail;
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final isAuthenticated = authStatus == AuthStatus.authenticated;

    return CardContainer(
      onTap: () => context.push(AppRoutes.account),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(
            icon: Icons.cloud_outlined,
            title: 'Compte et synchronisation',
          ),
          Text(
            isAuthenticated ? (email ?? 'Connecté') : 'Non connecté',
            style: theme.textTheme.titleSmall,
          ),
          Text(
            isAuthenticated && settings.syncEnabled
                ? 'Synchronisation activée'
                : 'Synchronisation désactivée',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => context.push(AppRoutes.account),
              icon: const Icon(Icons.chevron_right),
              iconAlignment: IconAlignment.end,
              label: const Text('Gérer'),
            ),
          ),
        ],
      ),
    );
  }
}
