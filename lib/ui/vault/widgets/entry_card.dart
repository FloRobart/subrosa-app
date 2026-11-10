import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';

/// An account in a list: title, user name and a quick copy of the password.
class EntryCard extends StatelessWidget {
  const EntryCard({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onCopyPassword,
    this.badge,
  });

  final EntrySummary entry;
  final VoidCallback onTap;
  final VoidCallback onCopyPassword;

  /// Small text shown next to the title, like "suggestion" in the autofill screen.
  /// An expired account shows "expiré" when no other badge is given.
  final String? badge;

  String? get _badge {
    if (badge != null) {
      return badge;
    }

    return entry.isExpired ? 'expiré' : null;
  }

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
          CircleAvatar(
            backgroundColor: theme.colorScheme.primaryContainer,
            foregroundColor: theme.colorScheme.onPrimaryContainer,
            child: Text(
              entry.title.isEmpty ? '?' : entry.title.characters.first.toUpperCase(),
            ),
          ),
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
                    if (_badge != null) ...[
                      const SizedBox(width: 8),
                      Chip(
                        label: Text(_badge!, style: theme.textTheme.labelSmall),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                      ),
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
