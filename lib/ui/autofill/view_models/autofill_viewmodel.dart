import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/autofill/autofill_request.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/autofill/autofill_usecase.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';

/// Provides what Android asked when it opened the application, null outside of autofill.
/// Disposed with the screen that reads it, and invalidated whenever the screen starts or
/// comes back to the foreground: a request of a previous launch is never reused.
final autofillRequestProvider = FutureProvider.autoDispose<AutofillRequest?>((
  ref,
) {
  return ref.read(autofillUseCaseProvider).readRequest();
});

/// The user trusts the browser of [request], after a confirmation: its signature is
/// remembered, and the request is read again with the website it shows now believed.
Future<void> trustBrowserOf(
  BuildContext context,
  WidgetRef ref,
  AutofillRequest request,
  String browserPackage,
) async {
  final confirmed = await showConfirmationDialog(
    context,
    title: 'Faire confiance à ce navigateur ?',
    message:
        'SubRosa retiendra la signature de « $browserPackage » et croira désormais '
        'les sites qu\'il affiche. Ne continuez que si vous avez installé ce navigateur '
        'vous-même, depuis une source sûre (F-Droid, Google Play, site de son éditeur).',
    confirmLabel: 'Faire confiance',
  );
  if (!confirmed) {
    return;
  }

  final trusted = await ref.read(autofillUseCaseProvider).trustBrowser(request);
  if (!context.mounted) {
    return;
  }
  if (!trusted) {
    showAppSnackBar(
      context,
      'Android n\'a pas donné la signature de ce navigateur.',
      isError: true,
    );
    return;
  }

  ref.invalidate(autofillRequestProvider);
}

/// Sends the account just saved from the autofill window to the server, before the
/// window closes: locking the vault cancels the synchronisation scheduled a few seconds
/// after a change, and the window gets no other occasion.
///
/// The wait is bounded, so that a slow server does not hold the window open. An account
/// not sent in time stays flagged on the device: the application sends it at its next
/// synchronisation.
Future<void> sendSavedAccount(WidgetRef ref) {
  return ref
      .read(syncUseCaseProvider)
      .synchronizeInBackground()
      .timeout(Constantes.autofillSyncTimeout, onTimeout: () {});
}

/// Closes the autofill window once Android has its answer, after locking the vault when
/// it is open. After a save, the plugin only sends the window to the background
/// (moveTaskToBack, without finish): the activity would stay alive and unlocked, and
/// would serve the same request again at the next launch.
///
/// When the plugin already finished the window (fill, cancel), the extra close is a
/// no-op for Android. Everything is read from [ref] before the first await: locking the
/// vault makes the router replace the screen, after which [ref] can no longer be used.
Future<void> closeAutofillWindow(WidgetRef ref) async {
  final isUnlocked =
      ref.read(vaultSessionProvider).status == VaultStatus.unlocked;
  final vaultUseCase = ref.read(vaultUseCaseProvider);

  if (isUnlocked) {
    await vaultUseCase.lock();
  }
  await SystemNavigator.pop();
}
