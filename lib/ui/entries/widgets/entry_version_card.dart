import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/models/vault/entry_version.dart';
import 'package:subrosa_app/ui/core/ui/utils/format_date.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_field_tile.dart';

/// A previous version of an account: the values that the next version replaced, ready to
/// be copied, and every other field on demand.
class EntryVersionCard extends StatefulWidget {
  const EntryVersionCard({
    super.key,
    required this.version,
    required this.onRestore,
  });

  final EntryVersion version;
  final VoidCallback onRestore;

  @override
  State<EntryVersionCard> createState() => _EntryVersionCardState();
}

class _EntryVersionCardState extends State<EntryVersionCard> {
  /// Lines shown of long notes until the user asks to see everything.
  static const int _summaryLines = 5;

  bool _showsEverything = false;

  Iterable<EntryField> get _shownFields {
    if (!_showsEverything) {
      return widget.version.replacedFields;
    }

    return widget.version.details.fields.where(
      (field) => field.value.isNotEmpty,
    );
  }

  void _toggleEverything() {
    setState(() => _showsEverything = !_showsEverything);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final version = widget.version;
    final secondaryStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Version du ${formatDate(version.details.lastModified)}',
              style: theme.textTheme.titleSmall,
            ),
          ),
          Text(
            'Remplacée le ${formatDate(version.replacedAt)}',
            style: secondaryStyle,
          ),

          const SizedBox(height: 8),

          for (final field in _shownFields)
            EntryFieldTile(
              key: ValueKey(field.name),
              field: field,
              maxLines: _showsEverything ? null : _summaryLines,
            ),

          if (version.addedFieldNames.isNotEmpty)
            Text(
              'Ajouté ensuite : '
              '${version.addedFieldNames.map(entryFieldLabel).join(', ')}',
              style: secondaryStyle,
            ),

          const SizedBox(height: 8),

          _buildActions(),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      children: [
        TextButton.icon(
          onPressed: _toggleEverything,
          icon: Icon(_showsEverything ? Icons.expand_less : Icons.expand_more),
          label: Text(_showsEverything ? 'Réduire' : 'Tout afficher'),
        ),
        TextButton.icon(
          onPressed: widget.onRestore,
          icon: const Icon(Icons.restore),
          label: const Text('Restaurer'),
        ),
      ],
    );
  }
}
