import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/ui/core/themes/status_colors.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/vault/widgets/entry_avatar.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';

/// An account in a list: avatar, title, user name and a quick copy of the password.
class EntryCard extends StatelessWidget {
  const EntryCard({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onCopyPassword,
  });

  final EntrySummary entry;
  final VoidCallback onTap;
  final VoidCallback onCopyPassword;

  String get _subtitle {
    if (entry.username.isNotEmpty) {
      return entry.username;
    }

    return DomainMatcher.hostOf(entry.url) ?? entry.androidPackage ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CardContainer(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          EntryAvatar(entry: entry),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.title.isEmpty ? 'Sans titre' : entry.title,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (entry.isExpired) ...[
                      const SizedBox(width: 8),
                      const _ExpiredBadge(),
                    ],
                  ],
                ),
                if (_subtitle.isNotEmpty)
                  Text(
                    _subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copier le mot de passe',
            onPressed: onCopyPassword,
            icon: const Icon(Icons.key_outlined),
          ),
        ],
      ),
    );
  }
}

/// Tells, next to its title, that an account has expired.
class _ExpiredBadge extends StatelessWidget {
  const _ExpiredBadge();

  @override
  Widget build(BuildContext context) {
    final warningColor = StatusColors.of(context).warning;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.schedule, size: 16, color: warningColor),
        const SizedBox(width: 4),
        Text(
          'expiré',
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: warningColor),
        ),
      ],
    );
  }
}
