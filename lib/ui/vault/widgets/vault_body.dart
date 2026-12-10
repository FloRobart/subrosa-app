import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/vault/group_content.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/widgets/empty_state.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';
import 'package:subrosa_app/ui/vault/view_models/entry_action.dart';
import 'package:subrosa_app/ui/vault/view_models/group_action.dart';
import 'package:subrosa_app/ui/vault/widgets/breadcrumb_bar.dart';
import 'package:subrosa_app/ui/vault/widgets/entry_card.dart';
import 'package:subrosa_app/ui/vault/widgets/group_card.dart';

/// Content of a folder: its path, its sub folders and its accounts.
class VaultBody extends ConsumerWidget {
  const VaultBody({super.key, required this.content});

  final GroupContent content;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entryAction = EntryAction(ref, context);
    final groupAction = GroupAction(ref, context);
    final isEmpty = content.groups.isEmpty && content.entries.isEmpty;

    return Column(
      children: [
        if (content.breadcrumbs.length > 1)
          BreadcrumbBar(
            breadcrumbs: content.breadcrumbs,
            onGroupTap: (group) {
              if (group.parentUuid == null) {
                context.go(AppRoutes.home);
                return;
              }
              context.go(AppRoutes.groupPath(group.uuid));
            },
          ),

        Expanded(
          child: isEmpty
              ? EmptyState(
                  icon: content.group.isRecycleBin
                      ? Icons.delete_outline
                      : Icons.vpn_key_outlined,
                  title: content.group.isRecycleBin
                      ? 'La corbeille est vide'
                      : 'Aucun compte pour le moment',
                  message: content.group.isRecycleBin
                      ? null
                      : 'Ajoutez votre premier compte avec le bouton +',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                  children: [
                    if (content.groups.isNotEmpty) ...[
                      const SectionTitle(
                        icon: Icons.folder_outlined,
                        title: 'Dossiers',
                      ),
                      for (final group in content.groups)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GroupCard(
                            group: group,
                            onTap: () => groupAction.open(group),
                            onRename: () => groupAction.rename(group),
                            onDelete: () => groupAction.delete(group),
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                    if (content.entries.isNotEmpty) ...[
                      const SectionTitle(
                        icon: Icons.vpn_key_outlined,
                        title: 'Comptes',
                      ),
                      for (final entry in content.entries)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: EntryCard(
                            entry: entry,
                            onTap: () => entryAction.showDetails(entry),
                            onCopyPassword: () =>
                                entryAction.copyPassword(entry),
                          ),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
