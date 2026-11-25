import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';

/// Provides the [SyncActivation] shared by the screens that turn the synchronisation on.
final syncActivationProvider = Provider<SyncActivation>((ref) {
  return SyncActivation(
    syncUseCase: ref.read(syncUseCaseProvider),
    settingsController: ref.read(appSettingsProvider.notifier),
    authManager: ref.read(authNotifierProvider.notifier),
  );
});

/// What follows the yes of the user to the proposal of the synchronisation.
enum SyncProposalAnswer {
  /// The synchronisation is on: the vault is being sent.
  enabled,

  /// The user is not logged in: the login comes first, and turns it on once done.
  needsLogin,

  /// The account already keeps vaults on the server that this device is not linked to:
  /// the user chooses, on the account screen, between getting one of them here and
  /// sending this vault as one more.
  needsVaultChoice,
}

/// Turns the synchronisation on or off: from the switch of the account screen, from the
/// proposal shown at the top of the vault, after the login started from that proposal,
/// or once a vault was downloaded from the server. Also pauses it from a logout to the
/// next login.
class SyncActivation {
  SyncActivation({
    required this.syncUseCase,
    required this.settingsController,
    required this.authManager,
  });

  final SyncUseCase syncUseCase;
  final AppSettingsController settingsController;
  final AuthManager authManager;

  /// Turns the synchronisation on or off. Turning it on also answers the proposal for
  /// good, and synchronises at once: the vault is sent even when it is still empty.
  Future<void> setEnabled(bool enabled) async {
    await settingsController.change((settings) {
      return settings.copyWith(
        syncEnabled: enabled,
        syncProposalAnswered: settings.syncProposalAnswered || enabled,
      );
    });
    await syncUseCase.refreshState();
    if (!enabled) {
      return;
    }

    unawaited(syncUseCase.synchronizeInBackground());
  }

  /// The user said yes to the proposal: the synchronisation is turned on, unless the
  /// login or the choice of a vault of the account has to come first.
  /// Throws the exceptions of the synchronisation when the server cannot list the vaults.
  Future<SyncProposalAnswer> acceptProposal() async {
    if (!authManager.isAuthenticated) {
      return SyncProposalAnswer.needsLogin;
    }
    if (await syncUseCase.accountHasUnlinkedVaults()) {
      return SyncProposalAnswer.needsVaultChoice;
    }

    await setEnabled(true);
    return SyncProposalAnswer.enabled;
  }

  /// The user said no to the proposal: it is never shown again, and the switch of the
  /// account screen stays available.
  Future<void> declineProposal() {
    return settingsController.change((settings) {
      return settings.copyWith(syncProposalAnswered: true);
    });
  }

  /// The user logged out, or chose to stay logged out once the session ended by itself:
  /// the synchronisation waits for the next login without asking for it.
  Future<void> pauseUntilNextLogin() async {
    await settingsController.change((settings) {
      return settings.copyWith(syncPausedByLogout: true);
    });
    await syncUseCase.refreshState();
  }

  /// Once logged in, the synchronisation resumes at once: the changes made while logged
  /// out reach the other devices without waiting for the next change.
  Future<void> resumeAfterLogin() async {
    await settingsController.change((settings) {
      return settings.copyWith(syncPausedByLogout: false);
    });
    await syncUseCase.refreshState();
    unawaited(syncUseCase.synchronizeInBackground());
  }
}
