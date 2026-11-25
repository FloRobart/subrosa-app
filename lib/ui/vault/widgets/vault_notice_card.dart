import 'package:flutter/material.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';

/// A notice at the top of the vault: an icon, a title, a message and the buttons that
/// answer it, in the colours of the notice. Shared by the proposal of the
/// synchronisation and the banner of its failures, so that both look alike.
class VaultNoticeCard extends StatelessWidget {
  const VaultNoticeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: CardContainer(
        color: backgroundColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTitle(theme),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(color: foregroundColor),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: actions,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitle(ThemeData theme) {
    return Row(
      children: [
        Icon(icon, color: foregroundColor),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(color: foregroundColor),
          ),
        ),
      ],
    );
  }
}
