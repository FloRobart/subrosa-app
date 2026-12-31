import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/vault/entry_version.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/ui/core/ui/utils/format_date.dart';
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';
import 'package:subrosa_app/ui/core/ui/widgets/empty_state.dart';
import 'package:subrosa_app/ui/entries/view_models/entry_history_viewmodel.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_version_card.dart';

/// The previous versions of an account, to find an old value or to restore one of them.
class EntryHistoryScreen extends ConsumerWidget {
  const EntryHistoryScreen({super.key, required this.uuid});

  final String uuid;

  /// Goes back to the account once the version is restored.
  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    EntryVersion version,
  ) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Restaurer cette version',
      message:
          'Le compte reprendra ses valeurs du '
          '${formatDate(version.details.lastModified)}, sans les champs ajoutés depuis. '
          'Sa version actuelle restera dans l\'historique.',
      confirmLabel: 'Restaurer',
    );
    if (!confirmed) {
      return;
    }

    try {
      await ref.read(entryUseCaseProvider).restoreVersion(uuid, version);
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, 'La restauration a échoué.', isError: true);
      }
      return;
    }

    if (context.mounted) {
      showAppSnackBar(context, 'Version restaurée.');
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versions = ref.watch(previousVersionsProvider(uuid));
    if (versions.isEmpty) {
      return const BaseApp(
        title: 'Historique',
        body: EmptyState(
          icon: Icons.history,
          title: 'Aucune version précédente',
          message:
              'Chaque modification du compte gardera ici les valeurs qu\'elle remplace.',
        ),
      );
    }

    return BaseApp(
      title: 'Historique',
      body: ListView(
        padding: readablePadding(context, const EdgeInsets.all(12)),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Chaque version montre les valeurs modifiées ou retirées ensuite.',
            ),
          ),

          for (final version in versions) ...[
            const SizedBox(height: 12),
            EntryVersionCard(
              key: ValueKey(version),
              version: version,
              onRestore: () => _restore(context, ref, version),
            ),
          ],
        ],
      ),
    );
  }
}
