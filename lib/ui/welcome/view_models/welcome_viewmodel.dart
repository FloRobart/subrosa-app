import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// Provides an instance of [WelcomeViewModel].
final welcomeViewModelProvider = Provider<WelcomeViewModel>((ref) {
  return WelcomeViewModel(vaultUseCase: ref.read(vaultUseCaseProvider));
});

/// Logic of the welcome screen: the first choice between a new and an existing vault.
class WelcomeViewModel {
  WelcomeViewModel({required this.vaultUseCase});

  final VaultUseCase vaultUseCase;

  /// Lets the user choose an existing file. Returns false when cancelled.
  Future<bool> importExistingVault() {
    return vaultUseCase.importExistingVault();
  }
}
