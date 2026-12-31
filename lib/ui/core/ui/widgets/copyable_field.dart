import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/security/clipboard_service.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';

/// A value of an account with a copy button. A secret is hidden until the user
/// reveals it, and it is removed from the clipboard after a delay. A secret is never
/// selectable: the selection toolbar of the system would copy it without the sensitive
/// flag, share it or send it to another application.
class CopyableField extends ConsumerStatefulWidget {
  const CopyableField({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.isSecret = false,
    this.maxLines,
    this.extraAction,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isSecret;

  /// Number of lines after which a value that is not secret is cut, null to show all of
  /// it. The copy button always copies the whole value.
  final int? maxLines;

  /// Extra action like opening a URL, shown before the copy button: this one is always
  /// the last, so that the copy buttons of the fields line up.
  final Widget? extraAction;

  @override
  ConsumerState<CopyableField> createState() => _CopyableFieldState();
}

class _CopyableFieldState extends ConsumerState<CopyableField> {
  bool _revealed = false;

  Future<void> _copy() async {
    final clipboard = ref.read(clipboardServiceProvider);
    if (widget.isSecret) {
      await clipboard.copySecret(widget.value);
    } else {
      await clipboard.copyText(widget.value);
    }

    if (mounted) {
      showAppSnackBar(context, '${widget.label} copié.');
    }
  }

  /// Only a whole value that is not secret can be selected, see the class documentation.
  Widget _buildValue(ThemeData theme, String displayedValue) {
    if (widget.isSecret) {
      return Text(
        displayedValue,
        style: theme.textTheme.bodyLarge?.copyWith(fontFamily: 'monospace'),
      );
    }

    /* An ellipsis would be missing when the cut falls at the end of a line of the
       value: the fade always tells that there is more to read */
    if (widget.maxLines != null) {
      return Text(
        displayedValue,
        maxLines: widget.maxLines,
        overflow: TextOverflow.fade,
        style: theme.textTheme.bodyLarge,
      );
    }

    return SelectableText(displayedValue, style: theme.textTheme.bodyLarge);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isHidden = widget.isSecret && !_revealed;
    final displayedValue = isHidden ? '••••••••••••' : widget.value;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            widget.icon,
            size: 22,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                _buildValue(theme, displayedValue),
              ],
            ),
          ),
          if (widget.isSecret)
            IconButton(
              tooltip: isHidden ? 'Afficher' : 'Masquer',
              onPressed: () => setState(() => _revealed = !_revealed),
              icon: Icon(
                isHidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          if (widget.extraAction != null) widget.extraAction!,
          IconButton(
            tooltip: 'Copier',
            onPressed: widget.value.isEmpty ? null : _copy,
            icon: const Icon(Icons.copy_outlined),
          ),
        ],
      ),
    );
  }
}
