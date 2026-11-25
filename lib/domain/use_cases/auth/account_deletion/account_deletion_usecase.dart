import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/auth/auth_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// Provides an instance of [AccountDeletionUseCase].
final accountDeletionUseCaseProvider = Provider<AccountDeletionUseCase>((ref) {
  return AccountDeletionUseCase(
    authRepository: ref.read(authRepositoryProvider),
    syncUseCase: ref.read(syncUseCaseProvider),
    vaultUseCase: ref.read(vaultUseCaseProvider),
    session: ref.read(vaultSessionProvider.notifier),
  );
});

/// Deletion of the account and of everything the servers keep for it.
///
/// The vaults of the synchronisation server are deleted first, with the token of the
/// account: once the account is deleted, its token opens nothing any more, and the
/// vaults would stay on the server for good. When the deletion of the account fails
/// afterwards, the device stays logged in: a new attempt finds no vault left on the
/// server and only deletes the account. The vault of the device is never touched.
class AccountDeletionUseCase {
  AccountDeletionUseCase({
    required this.authRepository,
    required this.syncUseCase,
    required this.vaultUseCase,
    required this.session,
  });

  final AuthRepository authRepository;
  final SyncUseCase syncUseCase;
  final VaultUseCase vaultUseCase;
  final VaultSessionManager session;

  /// Deletes the vaults of the server, then the account. [masterPassword] is checked
  /// first when a vault is open: whoever holds the unlocked device must not be able to
  /// destroy the copies of its owner.
  /// Throws [InvalidMasterPasswordException] for a wrong master password, the
  /// exceptions of the synchronisation when the vaults could not be deleted (nothing was
  /// deleted then), and [AccountDeletionException] when only the account remains.
  Future<void> deleteAccount({String? masterPassword}) async {
    _verifyMasterPasswordOfOpenVault(masterPassword);

    await syncUseCase.deleteAllRemoteVaults();
    await authRepository.deleteAccount();
  }

  void _verifyMasterPasswordOfOpenVault(String? masterPassword) {
    if (!session.isUnlocked) {
      return;
    }

    vaultUseCase.verifyMasterPassword(masterPassword ?? '');
  }
}
