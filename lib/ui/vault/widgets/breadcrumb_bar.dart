import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';

/// Path of the current folder, each parent can be tapped to go back to it.
class BreadcrumbBar extends StatelessWidget {
  const BreadcrumbBar({
    super.key,
    required this.breadcrumbs,
    required this.onGroupTap,
  });

  final List<GroupSummary> breadcrumbs;
  final ValueChanged<GroupSummary> onGroupTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          for (var index = 0; index < breadcrumbs.length; index++) ...[
            if (index > 0)
              Icon(
                Icons.chevron_right,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            TextButton(
              onPressed: index == breadcrumbs.length - 1
                  ? null
                  : () => onGroupTap(breadcrumbs[index]),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(index == 0 ? 'Accueil' : breadcrumbs[index].name),
            ),
          ],
        ],
      ),
    );
  }
}
