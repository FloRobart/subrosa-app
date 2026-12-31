import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/models/vault/standard_field_names.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/utils/format_date.dart';
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/empty_state.dart';
import 'package:subrosa_app/ui/entries/view_models/entry_details_viewmodel.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_field_tile.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_history_card.dart';
import 'package:subrosa_app/ui/vault/view_models/entry_action.dart';
import 'package:url_launcher/url_launcher.dart';

/// Every value of an account, with copy buttons.
class EntryDetailsScreen extends ConsumerWidget {
  const EntryDetailsScreen({super.key, required this.uuid});

  final String uuid;

  Future<void> _openUrl(BuildContext context, String url) async {
    final withScheme = url.contains('://') ? url : 'https://$url';
    final uri = Uri.tryParse(withScheme);
    final opened =
        uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      showAppSnackBar(
        context,
        'Impossible d\'ouvrir cette adresse.',
        isError: true,
      );
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    EntryDetails entry,
  ) async {
    final isInRecycleBin = ref
        .read(groupUseCaseProvider)
        .getGroupPaths()
        .every((path) => path.group.uuid != entry.groupUuid);
    final summary = EntrySummary(
      uuid: entry.uuid,
      title: entry.title,
      username: entry.username,
      url: entry.url,
      groupUuid: entry.groupUuid,
      lastModified: entry.lastModified,
      iconIndex: entry.iconIndex,
    );

    final deleted = await EntryAction(
      ref,
      context,
    ).delete(summary, isInRecycleBin: isInRecycleBin);
    if (deleted && context.mounted) {
      context.pop();
    }
  }

  /// The title is already in the bar of the screen, and the notes have their own card.
  /// The user name and the password are shown even when they are empty.
  bool _isInFieldsCard(EntryField field) {
    return switch (field.name) {
      StandardFieldNames.title || StandardFieldNames.notes => false,
      StandardFieldNames.url => field.value.isNotEmpty,
      _ => true,
    };
  }

  /// The button which opens a website, null for the other fields.
  Widget? _buildOpenButton(BuildContext context, EntryField field) {
    final isWebsite =
        field.name == StandardFieldNames.url &&
        !field.value.startsWith('androidapp://');
    if (!isWebsite) {
      return null;
    }

    return IconButton(
      tooltip: 'Ouvrir',
      onPressed: () => _openUrl(context, field.value),
      icon: const Icon(Icons.open_in_new),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final entry = ref.watch(entryDetailsProvider(uuid));
    if (entry == null) {
      return const BaseApp(
        title: 'Compte',
        body: EmptyState(
          icon: Icons.error_outline,
          title: 'Ce compte n\'existe plus',
        ),
      );
    }

    return BaseApp(
      title: entry.title.isEmpty ? 'Sans titre' : entry.title,
      actions: [
        IconButton(
          tooltip: 'Modifier',
          onPressed: () => context.push(AppRoutes.editEntryPath(entry.uuid)),
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          tooltip: 'Supprimer',
          onPressed: () => _delete(context, ref, entry),
          icon: const Icon(Icons.delete_outline),
        ),
      ],
      body: ListView(
        padding: readablePadding(context, const EdgeInsets.all(12)),
        children: [
          CardContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final field in entry.fields.where(_isInFieldsCard))
                  EntryFieldTile(
                    field: field,
                    extraAction: _buildOpenButton(context, field),
                  ),
              ],
            ),
          ),

          if (entry.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            CardContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Notes', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  SelectableText(entry.notes),
                ],
              ),
            ),
          ],

          EntryHistoryCard(entryUuid: entry.uuid),

          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dossier : ${entry.groupName}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Modifié le ${formatDate(entry.lastModified)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Créé le ${formatDate(entry.createdAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
