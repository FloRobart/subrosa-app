import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/use_cases/auth/account_deletion/account_deletion_usecase.dart';
import 'package:subrosa_app/domain/use_cases/auth/login/login_usecase.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/domain/use_cases/web/web_session_usecase.dart';
import 'package:subrosa_app/ui/core/settings/sync_activation.dart';

/// Provides an instance of [AccountViewModel].
final accountViewModelProvider = Provider<AccountViewModel>((ref) {
  final isWeb = ref.read(appModeProvider) == AppMode.web;

  return AccountViewModel(
    loginUseCase: ref.read(loginUseCaseProvider),
    accountDeletionUseCase: ref.read(accountDeletionUseCaseProvider),
    syncUseCase: ref.read(syncUseCaseProvider),
    vaultUseCase: ref.read(vaultUseCaseProvider),
    syncActivation: ref.read(syncActivationProvider),
    webSessionUseCase: isWeb ? ref.read(webSessionUseCaseProvider) : null,
  );
});

/// Provides the vaults of the user on the server.
final remoteVaultsProvider = FutureProvider.autoDispose<List<RemoteVault>>((
  ref,
) {
  return ref.read(syncUseCaseProvider).listRemoteVaults();
});

/// Logic of the account and synchronisation screen.
class AccountViewModel {
  AccountViewModel({
    required this.loginUseCase,
    required this.accountDeletionUseCase,
    required this.syncUseCase,
    required this.vaultUseCase,
    required this.syncActivation,
    this.webSessionUseCase,
  });

  final LoginUseCase loginUseCase;
  final AccountDeletionUseCase accountDeletionUseCase;
  final SyncUseCase syncUseCase;
  final VaultUseCase vaultUseCase;
  final SyncActivation syncActivation;

  /// The visits of the web version, null in the applications.
  final WebSessionUseCase? webSessionUseCase;

  /// Logs out. The synchronisation waits for the next login without asking for it,
  /// since the user ended the session. The web version forgets the open vault too:
  /// the browser keeps nothing. Throws when the server could not be told, once the
  /// device is logged out anyway.
  Future<void> logout() async {
    final webSession = webSessionUseCase;
    if (webSession != null) {
      return webSession.logout();
    }

    try {
      await loginUseCase.logout();
    } finally {
      await syncActivation.pauseUntilNextLogin();
    }
  }

  /// Deletes the account and the vaults it keeps on the server: the synchronisation is
  /// turned off, the vault of the device stays as it is. The web version forgets the
  /// open vault instead: it only lived in the page. Throws the exceptions of
  /// [AccountDeletionUseCase.deleteAccount].
  Future<void> deleteAccount({String? masterPassword}) async {
    await accountDeletionUseCase.deleteAccount(masterPassword: masterPassword);

    final webSession = webSessionUseCase;
    if (webSession != null) {
      return webSession.forgetVault();
    }

    await syncActivation.setEnabled(false);
  }

  Future<void> setSyncEnabled(bool enabled) =>
      syncActivation.setEnabled(enabled);

  Future<SyncOutcome> synchronize({
    String? remotePassword,
    bool? keepRemotePassword,
  }) {
    return syncUseCase.synchronize(
      remotePassword: remotePassword,
      keepRemotePassword: keepRemotePassword,
    );
  }

  /// Whether the vault now opens with [password], null while it is locked. Asked after a
  /// synchronisation that had to choose between two master passwords: only the vault
  /// itself tells which one it kept, whatever stopped the synchronisation on the way.
  bool? vaultOpensWith(String password) =>
      vaultUseCase.isMasterPassword(password);

  /// The user chose to send the vault of this device as a new vault of the account,
  /// next to the ones the account already keeps.
  Future<SyncOutcome> sendAsNewRemoteVault() {
    return syncUseCase.synchronize(createRemoteVault: true);
  }

  Future<void> refreshState() => syncUseCase.refreshState();

  /// Gets a vault of the server on this device, and keeps it synchronised: the user got
  /// it from the account to share it with the other devices. The synchronisation turned
  /// on merges it with the open vault when both are the same vault. [onStep] is told each
  /// step as it starts.
  Future<RemoteVaultAdoption> adoptRemoteVault(
    RemoteVault vault,
    String masterPassword, {
    void Function(RemoteVaultAdoptionStep step)? onStep,
  }) async {
    final adoption = await syncUseCase.adoptRemoteVault(
      vault,
      masterPassword,
      onStep: onStep,
    );
    await syncActivation.setEnabled(true);

    return adoption;
  }

  /// True when getting [vault] on this device would leave behind changes that the
  /// locked vault of the device never sent.
  Future<bool> adoptionWouldAbandonChanges(RemoteVault vault) {
    return syncUseCase.adoptionWouldAbandonChanges(vault.id);
  }

  Future<void> unlinkRemoteVault() => syncUseCase.unlinkRemoteVault();

  /// Deletes a vault of the server. Deleting the one this device synchronises turns the
  /// synchronisation off: it would otherwise send the vault again at the next change.
  /// Returns true in that case.
  Future<bool> deleteRemoteVault(RemoteVault vault) async {
    final wasLinked = await syncUseCase.deleteRemoteVault(vault.id);
    if (wasLinked) {
      await syncActivation.setEnabled(false);
    }

    return wasLinked;
  }
}
