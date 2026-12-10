import 'package:flutter/material.dart';
import 'package:subrosa_app/ui/core/themes/theme.dart';

/// Warns that an application has the name of a browser but a signature SubRosa does
/// not know: the website it announces is not believed until the user trusts it.
class UnrecognisedBrowserWarning extends StatelessWidget {
  const UnrecognisedBrowserWarning({
    super.key,
    required this.browserPackage,
    required this.onTrust,
  });

  /// The package name of the application, the only name it cannot choose freely.
  final String browserPackage;

  /// Called when the user chooses to trust this browser.
  final VoidCallback onTrust;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.warning_amber_outlined,
                color: AppTheme.warningColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'SubRosa ne reconnaît pas la signature du navigateur « $browserPackage » : '
                  'le site qu\'il affiche n\'est pas pris en compte. Si vous avez installé ce '
                  'navigateur vous-même depuis une source sûre, vous pouvez lui faire confiance.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onTrust,
              child: const Text('Faire confiance à ce navigateur'),
            ),
          ),
        ],
      ),
    );
  }
}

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
          const Icon(
            Icons.warning_amber_outlined,
            color: AppTheme.warningColor,
          ),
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
