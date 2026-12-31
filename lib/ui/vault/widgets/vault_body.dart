import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/vault/group_content.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';
import 'package:subrosa_app/ui/core/ui/widgets/empty_state.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';
import 'package:subrosa_app/ui/vault/view_models/entry_action.dart';
import 'package:subrosa_app/ui/vault/view_models/group_action.dart';
import 'package:subrosa_app/ui/vault/widgets/breadcrumb_bar.dart';
import 'package:subrosa_app/ui/vault/widgets/entry_card.dart';
import 'package:subrosa_app/ui/vault/widgets/group_card.dart';

/// Content of a folder: its path, its sub folders and its accounts.
class VaultBody extends ConsumerWidget {
  const VaultBody({super.key, required this.content, this.notices});

  final GroupContent content;

  /// Shown above the content and scrolled with it: fixed notices would leave little room
  /// for the accounts on a small screen, and none with a large text.
  final Widget? notices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEmpty = content.groups.isEmpty && content.entries.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: readablePadding(context, EdgeInsets.zero),
                sliver: SliverToBoxAdapter(child: notices),
              ),
              if (isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(),
                )
              else
                SliverPadding(
                  padding: readablePadding(
                    context,
                    const EdgeInsets.fromLTRB(12, 12, 12, 96),
                  ),
                  sliver: SliverList.list(
                    children: [
                      if (content.groups.isNotEmpty)
                        ..._buildGroups(GroupAction(ref, context)),
                      if (content.entries.isNotEmpty)
                        ..._buildEntries(EntryAction(ref, context)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    if (content.group.isRecycleBin) {
      return const EmptyState(
        icon: Icons.delete_outline,
        title: 'La corbeille est vide',
      );
    }

    return const EmptyState(
      icon: Icons.vpn_key_outlined,
      title: 'Aucun compte pour le moment',
      message: 'Ajoutez votre premier compte avec le bouton +',
    );
  }

  List<Widget> _buildGroups(GroupAction groupAction) {
    return [
      const SectionTitle(icon: Icons.folder_outlined, title: 'Dossiers'),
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
    ];
  }

  List<Widget> _buildEntries(EntryAction entryAction) {
    return [
      const SectionTitle(icon: Icons.vpn_key_outlined, title: 'Comptes'),
      for (final entry in content.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: EntryCard(
            entry: entry,
            onTap: () => entryAction.showDetails(entry),
            onCopyPassword: () => entryAction.copyPassword(entry),
          ),
        ),
    ];
  }
}
