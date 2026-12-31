import 'package:flutter/material.dart';
import 'package:subrosa_app/ui/core/themes/status_colors.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';

/// A warning to read before going on, with the button that answers it if there is one.
class WarningCard extends StatelessWidget {
  const WarningCard({super.key, required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final warningColor = StatusColors.of(context).warning;

    return CardContainer(
      accentColor: warningColor,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_outlined, color: warningColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          ?action,
        ],
      ),
    );
  }
}
