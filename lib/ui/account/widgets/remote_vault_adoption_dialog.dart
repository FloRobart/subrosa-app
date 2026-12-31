import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/account/view_models/account_viewmodel.dart';
import 'package:subrosa_app/ui/account/widgets/remote_vault_adoption_progress.dart';
import 'package:subrosa_app/ui/core/ui/forms/password_field.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';

/// Gets [vault] on this device: asks its master password, shows each step until the vault
/// is ready, then leads to its accounts. A failure is explained in the dialog, where the
/// user can try again.
Future<void> showRemoteVaultAdoptionDialog(
  BuildContext context,
  RemoteVault vault,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _RemoteVaultAdoptionDialog(vault: vault),
  );
}

class _RemoteVaultAdoptionDialog extends ConsumerStatefulWidget {
  const _RemoteVaultAdoptionDialog({required this.vault});

  final RemoteVault vault;

  @override
  ConsumerState<_RemoteVaultAdoptionDialog> createState() =>
      _RemoteVaultAdoptionDialogState();
}

class _RemoteVaultAdoptionDialogState
    extends ConsumerState<_RemoteVaultAdoptionDialog> {
  /// The same whatever the dialog shows: a long error would otherwise stretch it across
  /// the window of a computer. A phone gives it what it has.
  static const double _contentWidth = 400;

  final TextEditingController _passwordController = TextEditingController();

  /// True when a vault is open on this device: the one of the server takes its place.
  late final bool _replacesOpenVault;

  /// Null while the master password is asked.
  RemoteVaultAdoptionStep? _runningStep;

  /// Why the last try failed, null when none did.
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _replacesOpenVault =
        ref.read(vaultSessionProvider).status == VaultStatus.unlocked;
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _adoptVault() async {
    /* A second tap can come before the loading takes the place of the button */
    final isAlreadyRunning = _runningStep != null;
    final masterPassword = _passwordController.text;
    if (isAlreadyRunning || masterPassword.isEmpty) {
      return;
    }

    /* The router may remove the dialog as soon as the vault is open: the navigator is
       still there to show the message which ends the wait */
    final navigator = Navigator.of(context);

    final RemoteVaultAdoption adoption;
    try {
      adoption = await ref
          .read(accountViewModelProvider)
          .adoptRemoteVault(widget.vault, masterPassword, onStep: _showStep);
    } on Object catch (error) {
      _showError(error);
      return;
    }

    if (navigator.mounted) {
      _finish(navigator, adoption);
    }
  }

  void _showStep(RemoteVaultAdoptionStep step) {
    if (!mounted) {
      return;
    }

    setState(() {
      _runningStep = step;
      _errorMessage = null;
    });
  }

  void _showError(Object error) {
    if (!mounted) {
      return;
    }

    setState(() {
      _runningStep = null;
      _errorMessage = _errorMessageOf(error);
    });
  }

  /// Leaves the dialog, unless the router already did, and tells what was done.
  void _finish(NavigatorState navigator, RemoteVaultAdoption adoption) {
    if (adoption == RemoteVaultAdoption.linkedToOpenVault) {
      if (mounted) {
        navigator.pop();
      }
      showAppSnackBar(
        navigator.context,
        'C\'est le coffre déjà ouvert sur cet appareil : rien n\'est remplacé, il se '
        'synchronise avec le serveur.',
      );
      return;
    }

    if (mounted) {
      context.go(AppRoutes.home);
    }
    showAppSnackBar(
      navigator.context,
      'Coffre récupéré : il se synchronise avec votre compte.',
    );
  }

  /// What failed. Nothing changed on the device: the user can try again.
  static String _errorMessageOf(Object error) {
    return switch (error) {
      InvalidMasterPasswordException() => 'Mot de passe incorrect.',
      SyncOfflineException() =>
        'Le serveur est injoignable : vérifiez votre connexion, puis réessayez.',
      SyncServerBusyException() =>
        'Le serveur est occupé : réessayez dans quelques instants.',
      SyncNotLoggedInException() =>
        'Votre session a expiré : reconnectez-vous pour récupérer ce coffre.',
      SyncRemoteVaultNotFoundException() =>
        'Ce coffre n\'existe plus sur le serveur : il a sans doute été supprimé depuis un '
            'autre appareil.',
      VaultOpenException() =>
        'Le coffre reçu ne peut pas être ouvert : il est endommagé, ou utilise une '
            'fonction de KeePass que SubRosa ne connaît pas.',
      _ => SyncUseCase.errorMessageOf(error),
    };
  }

  /// The name of the vault has a line of its own: often long, it would be cut anywhere in
  /// a sentence. The title scrolls too: the keyboard leaves little room on a small phone.
  Widget _buildDialog({
    required String title,
    required List<Widget> content,
    List<Widget>? actions,
  }) {
    return AlertDialog(
      scrollable: true,
      title: Text(title),
      content: SizedBox(
        width: _contentWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.vault.name,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            ...content,
          ],
        ),
      ),
      actions: actions,
    );
  }

  /// The error comes before the field: below it, the keyboard could hide it.
  Widget _buildPasswordRequest() {
    final errorMessage = _errorMessage;

    return _buildDialog(
      title: 'Récupérer ce coffre',
      content: [
        const Text(
          'Saisissez son mot de passe principal pour le récupérer sur cet appareil.',
        ),
        if (_replacesOpenVault) ...[
          const SizedBox(height: 8),
          const Text(
            'Il prendra la place du coffre ouvert, dont le fichier reste sur l\'appareil.',
          ),
        ],
        if (errorMessage != null) ...[
          const SizedBox(height: 16),
          _AdoptionError(message: errorMessage),
        ],
        const SizedBox(height: 16),
        PasswordField(
          controller: _passwordController,
          label: 'Mot de passe principal',
          autofocus: true,
          onSubmitted: (_) => _adoptVault(),
        ),
      ],
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _adoptVault, child: const Text('Récupérer')),
      ],
    );
  }

  /// Cannot be closed: the user would not know what became of the vault.
  Widget _buildProgress(RemoteVaultAdoptionStep runningStep) {
    return PopScope(
      canPop: false,
      child: _buildDialog(
        title: 'Synchronisation en cours…',
        content: [
          const Text('Cela peut prendre quelques secondes.'),
          const SizedBox(height: 24),
          RemoteVaultAdoptionProgress(runningStep: runningStep),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final runningStep = _runningStep;
    if (runningStep == null) {
      return _buildPasswordRequest();
    }

    return _buildProgress(runningStep);
  }
}

/// Why the vault could not be got. Announced by a screen reader as soon as it is shown.
class _AdoptionError extends StatelessWidget {
  const _AdoptionError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: errorColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: TextStyle(color: errorColor)),
          ),
        ],
      ),
    );
  }
}
