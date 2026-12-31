import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/entries/view_models/entry_history_viewmodel.dart';

/// Opens the history of an account, from the screen of the account. Not shown for an
/// account without any previous version.
class EntryHistoryCard extends ConsumerWidget {
  const EntryHistoryCard({super.key, required this.entryUuid});

  final String entryUuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versionCount = ref.watch(previousVersionCountProvider(entryUuid));
    if (versionCount == 0) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: CardContainer(
        onTap: () => context.push(AppRoutes.entryHistoryPath(entryUuid)),
        child: Row(
          children: [
            Icon(
              Icons.history,
              size: 22,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Historique', style: theme.textTheme.titleSmall),
                  Text(
                    versionCount == 1
                        ? '1 version précédente'
                        : '$versionCount versions précédentes',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
