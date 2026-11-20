import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// Provides an instance of [UnlockViewModel].
final unlockViewModelProvider = Provider<UnlockViewModel>((ref) {
  return UnlockViewModel(vaultUseCase: ref.read(vaultUseCaseProvider));
});

/// Logic of the unlock screen.
class UnlockViewModel {
  UnlockViewModel({required this.vaultUseCase});

  final VaultUseCase vaultUseCase;

  Future<void> unlock(String masterPassword) {
    return vaultUseCase.unlock(masterPassword);
  }

  Future<bool> canUnlockWithBiometrics() {
    return vaultUseCase.canUnlockWithBiometrics();
  }

  Future<void> unlockWithBiometrics() {
    return vaultUseCase.unlockWithBiometrics();
  }

  /// Forgets the configured file to create or choose another one. The file is kept,
  /// and a vault of the private storage is listed on the welcome screen.
  Future<void> useAnotherFile() {
    return vaultUseCase.forgetVault(deleteFile: false);
  }
}
