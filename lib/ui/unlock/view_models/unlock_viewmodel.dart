import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/domain/use_cases/web/web_session_usecase.dart';

/// Provides an instance of [UnlockViewModel].
final unlockViewModelProvider = Provider<UnlockViewModel>((ref) {
  final isWeb = ref.read(appModeProvider) == AppMode.web;

  return UnlockViewModel(
    vaultUseCase: ref.read(vaultUseCaseProvider),
    webSessionUseCase: isWeb ? ref.read(webSessionUseCaseProvider) : null,
  );
});

/// Logic of the unlock screen.
class UnlockViewModel {
  UnlockViewModel({required this.vaultUseCase, this.webSessionUseCase});

  final VaultUseCase vaultUseCase;

  /// The visits of the web version, null in the applications.
  final WebSessionUseCase? webSessionUseCase;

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
  /// and a vault of the private storage is listed on the welcome screen. When the
  /// biometric unlock is on, the biometric prompt confirms first: it ends with the file.
  /// The web version forgets the vault of the page with its link to the server, and
  /// goes back to the vaults of the account.
  /// Throws [BiometricCancelledException] when the user does not confirm.
  Future<void> useAnotherFile() {
    final webSession = webSessionUseCase;
    if (webSession != null) {
      return webSession.forgetVault();
    }

    return vaultUseCase.forgetVault();
  }
}
