import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/ui/core/ui/utils/format_date.dart';

/// The two files have different master passwords: asks which one the merged vault keeps.
/// Returns true to adopt the password of the server, false to keep the one of this
/// device, null when the user cancels. The password changed most recently is proposed.
Future<bool?> showPasswordChoiceDialog(
  BuildContext context,
  SyncPasswordChoiceException choice,
) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => _PasswordChoiceDialog(choice: choice),
  );
}

class _PasswordChoiceDialog extends StatelessWidget {
  const _PasswordChoiceDialog({required this.choice});

  final SyncPasswordChoiceException choice;

  String _changedLabel(DateTime? changedAt) {
    if (changedAt == null) {
      return 'date de changement inconnue';
    }

    return 'changé le ${formatDate(changedAt)}';
  }

  @override
  Widget build(BuildContext context) {
    final keepRemote = FilledButton(
      onPressed: () => Navigator.of(context).pop(true),
      child: const Text('Adopter celui du serveur'),
    );
    final keepLocal = FilledButton(
      onPressed: () => Navigator.of(context).pop(false),
      child: const Text('Garder celui de cet appareil'),
    );

    return AlertDialog(
      title: const Text('Quel mot de passe principal conserver ?'),
      content: Text(
        'Le fichier du serveur et celui de cet appareil ont des mots de passe principaux '
        'différents. Les comptes seront fusionnés, puis le coffre sera protégé par un seul '
        'mot de passe, sur tous les appareils.\n\n'
        'Serveur : ${_changedLabel(choice.remoteKeyChangedAt)}.\n'
        'Cet appareil : ${_changedLabel(choice.localKeyChangedAt)}.\n\n'
        'Le mot de passe changé le plus récemment est proposé en premier.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        if (choice.remoteKeyIsNewer) ...[
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Garder celui de cet appareil'),
          ),
          keepRemote,
        ] else ...[
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Adopter celui du serveur'),
          ),
          keepLocal,
        ],
      ],
    );
  }
}
