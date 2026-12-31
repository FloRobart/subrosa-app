import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';

/// Path of the current folder, each parent can be tapped to go back to it.
class BreadcrumbBar extends StatelessWidget {
  const BreadcrumbBar({
    super.key,
    required this.breadcrumbs,
    required this.onGroupTap,
  });

  final List<GroupSummary> breadcrumbs;
  final ValueChanged<GroupSummary> onGroupTap;

  static const EdgeInsets _labelPadding = EdgeInsets.symmetric(horizontal: 8);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: readablePadding(
        context,
        const EdgeInsets.symmetric(horizontal: 4),
      ),
      child: Row(
        children: [
          for (final parent in breadcrumbs.take(breadcrumbs.length - 1)) ...[
            _buildParent(parent),
            _buildSeparator(context),
          ],
          _buildCurrentGroup(context, breadcrumbs.last),
        ],
      ),
    );
  }

  String _labelOf(GroupSummary group) {
    return group.parentUuid == null ? 'Accueil' : group.name;
  }

  Widget _buildParent(GroupSummary parent) {
    return TextButton(
      onPressed: () => onGroupTap(parent),
      style: TextButton.styleFrom(
        padding: _labelPadding,
        minimumSize: const Size.square(kMinInteractiveDimension),
      ),
      child: Text(_labelOf(parent)),
    );
  }

  Widget _buildSeparator(BuildContext context) {
    return Icon(
      Icons.chevron_right,
      size: 18,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }

  Widget _buildCurrentGroup(BuildContext context, GroupSummary currentGroup) {
    return Padding(
      padding: _labelPadding,
      child: Text(
        _labelOf(currentGroup),
        style: Theme.of(context).textTheme.labelLarge,
      ),
    );
  }
}
