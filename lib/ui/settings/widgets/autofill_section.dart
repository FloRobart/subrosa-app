import 'package:flutter/material.dart';
import 'package:flutter_autofill_service/flutter_autofill_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/ui/core/themes/status_colors.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';
import 'package:subrosa_app/ui/settings/view_models/settings_viewmodel.dart';

/// Activation of SubRosa as the autofill service of Android. The section includes the
/// space that follows it, so as not to leave a gap where it is not shown.
class AutofillSection extends ConsumerWidget {
  const AutofillSection({super.key});

  Future<void> _enable(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(settingsViewModelProvider).enableAutofill();
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Impossible d\'ouvrir les réglages Android.',
          isError: true,
        );
      }
    }
    ref.invalidate(autofillStatusProvider);
  }

  Future<void> _disable(BuildContext context, WidgetRef ref) async {
    await ref.read(settingsViewModelProvider).disableAutofill();
    ref.invalidate(autofillStatusProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final status =
        ref.watch(autofillStatusProvider).value ??
        AutofillServiceStatus.unsupported;
    if (status == AutofillServiceStatus.unsupported) {
      return const SizedBox.shrink();
    }

    final isEnabled = status == AutofillServiceStatus.enabled;
    final statusColors = StatusColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CardContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionTitle(
              icon: Icons.auto_fix_high_outlined,
              title: 'Remplissage automatique',
            ),

            Text(
              'Remplit vos identifiants dans les autres applications et navigateurs.',
              style: theme.textTheme.bodyMedium,
            ),

            const SizedBox(height: 8),

            Row(
              children: [
                Icon(
                  isEnabled
                      ? Icons.check_circle_outline
                      : Icons.cancel_outlined,
                  color: isEnabled
                      ? statusColors.success
                      : statusColors.warning,
                ),
                const SizedBox(width: 8),
                Text(isEnabled ? 'Activé' : 'Désactivé'),
              ],
            ),

            const SizedBox(height: 12),

            if (isEnabled)
              OutlinedButton.icon(
                onPressed: () => _disable(context, ref),
                icon: const Icon(Icons.block_outlined),
                label: const Text('Désactiver'),
              )
            else
              ElevatedButton.icon(
                onPressed: () => _enable(context, ref),
                icon: const Icon(Icons.settings_suggest_outlined),
                label: const Text('Activer dans les réglages Android'),
              ),
          ],
        ),
      ),
    );
  }
}
