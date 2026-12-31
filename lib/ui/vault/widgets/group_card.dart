import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';

/// A folder in a list, with a menu to rename or delete it.
class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.group,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });

  final GroupSummary group;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  String get _countLabel {
    final parts = <String>[
      if (group.groupCount > 0)
        group.groupCount == 1 ? '1 dossier' : '${group.groupCount} dossiers',
      if (group.entryCount > 0)
        group.entryCount == 1 ? '1 compte' : '${group.entryCount} comptes',
    ];
    if (parts.isEmpty) {
      return 'Vide';
    }

    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CardContainer(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          _GroupIcon(isRecycleBin: group.isRecycleBin),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.name,
                  style: theme.textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _countLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Options du dossier',
            onSelected: (value) {
              if (value == 'rename') {
                onRename();
                return;
              }
              onDelete();
            },
            itemBuilder: (context) => [
              if (!group.isRecycleBin)
                const PopupMenuItem(value: 'rename', child: Text('Renommer')),
              const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
            ],
          ),
        ],
      ),
    );
  }
}

/// The icon of a folder, as large as the avatar of an account to align the titles of a
/// list, but square to tell a folder from an account at a glance.
class _GroupIcon extends StatelessWidget {
  const _GroupIcon({required this.isRecycleBin});

  final bool isRecycleBin;

  static const double _side = 40;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: _side,
      height: _side,
      decoration: BoxDecoration(
        color: isRecycleBin
            ? colorScheme.surfaceContainerHighest
            : colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        isRecycleBin ? Icons.delete_outline : Icons.folder,
        color: isRecycleBin
            ? colorScheme.onSurfaceVariant
            : colorScheme.tertiary,
      ),
    );
  }
}
