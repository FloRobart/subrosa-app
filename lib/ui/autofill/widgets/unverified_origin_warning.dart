import 'package:flutter/material.dart';
import 'package:subrosa_app/ui/core/themes/theme.dart';

/// Warns that an application announced a website Android could not verify it owns:
/// a malicious application can pretend to be any website to collect its password.
class UnverifiedOriginWarning extends StatelessWidget {
  const UnverifiedOriginWarning({super.key, required this.claimedWebDomain});

  /// The website the application claims to show.
  final String claimedWebDomain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_outlined, color: AppTheme.warningColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Cette application annonce le site $claimedWebDomain, mais Android n\'a pas '
              'pu vérifier qu\'elle lui appartient. Seuls les comptes liés à l\'application '
              'elle-même sont proposés : vérifiez l\'application avant de choisir un autre compte.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
