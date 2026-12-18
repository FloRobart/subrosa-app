import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/repositories/web_session/last_opened_vault_local.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';
import 'package:subrosa_app/domain/use_cases/auth/login/login_usecase.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// Provides an instance of [WebSessionUseCase].
final webSessionUseCaseProvider = Provider<WebSessionUseCase>((ref) {
  return WebSessionUseCase(
    settingsRepository: ref.read(settingsRepositoryProvider),
    syncRepository: ref.read(syncRepositoryProvider),
    syncUseCase: ref.read(syncUseCaseProvider),
    vaultUseCase: ref.read(vaultUseCaseProvider),
    loginUseCase: ref.read(loginUseCaseProvider),
    session: ref.read(vaultSessionProvider.notifier),
    lastOpenedVault: const LastOpenedVaultLocal(),
  );
});

/// The visits of the web version, where the account comes first.
///
/// A browser keeps no vault: each visit downloads one from the server, unlocks it in the
/// page, and sends every change back to the server. What the browser keeps between two
/// visits is limited to the settings of the application, the login of the account and
/// the id of the vault opened last. The logout removes the last two.
class WebSessionUseCase {
  WebSessionUseCase({
    required this.settingsRepository,
    required this.syncRepository,
    required this.syncUseCase,
    required this.vaultUseCase,
    required this.loginUseCase,
    required this.session,
    required this.lastOpenedVault,
  });

  final SettingsRepository settingsRepository;
  final SyncRepository syncRepository;
  final SyncUseCase syncUseCase;
  final VaultUseCase vaultUseCase;
  final LoginUseCase loginUseCase;
  final VaultSessionManager session;
  final LastOpenedVaultLocal lastOpenedVault;

  /*=======*/
  /* VISIT */
  /*=======*/
  /// Starts a visit, before the first screen. The vault of the previous visit left with
  /// its page: its link with the server is forgotten. The synchronisation is the only way
  /// for a change to outlive the page, so it is always on.
  Future<void> startVisit() async {
    final settings = await settingsRepository.getAppSettings();
    await settingsRepository.saveAppSettings(
      settings.copyWith(
        syncEnabled: true,
        syncProposalAnswered: true,
        syncPausedByLogout: false,
      ),
    );

    await _forgetLinksWithServer();
  }

  /*===================*/
  /* VAULT OPENED LAST */
  /*===================*/
  Future<String?> lastOpenedVaultId() => lastOpenedVault.read();

  /// Remembers the vault the user opened: the next visit lists it first.
  Future<void> rememberOpenedVault(String remoteVaultId) {
    return lastOpenedVault.save(remoteVaultId);
  }

  /*=======*/
  /* LEAVE */
  /*=======*/
  /// Logs out, then forgets the open vault and everything the browser knows about it.
  /// The changes not sent yet are lost: the screens warn the user first. Throws when the
  /// server could not be told, once everything is forgotten anyway.
  Future<void> logout() async {
    try {
      await loginUseCase.logout();
    } finally {
      await forgetVault();
    }
  }

  /// Forgets the open vault, its link with the server and the vault opened last: before
  /// another vault of the account is opened, after a logout, or once the account is
  /// deleted, nothing of it stays in the browser.
  Future<void> forgetVault() async {
    if (session.configuredFile != null) {
      await vaultUseCase.forgetVault();
    }

    await _forgetLinksWithServer();
    await lastOpenedVault.forget();
    await syncUseCase.refreshState();
  }

  Future<void> _forgetLinksWithServer() async {
    await syncRepository.saveMetadata(const SyncMetadata());
    await syncRepository.forgetArchivedLinks();
  }
}
