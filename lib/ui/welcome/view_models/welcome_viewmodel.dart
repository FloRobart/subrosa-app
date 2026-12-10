import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// Provides an instance of [WelcomeViewModel].
final welcomeViewModelProvider = Provider<WelcomeViewModel>((ref) {
  return WelcomeViewModel(vaultUseCase: ref.read(vaultUseCaseProvider));
});

/// Provides the vaults kept in the private storage of this device, read again each
/// time the welcome screen is shown.
final deviceVaultsProvider = FutureProvider.autoDispose<List<VaultFileInfo>>((
  ref,
) {
  return ref.read(vaultUseCaseProvider).listDeviceVaults();
});

/// Logic of the welcome screen: the first choice between a new and an existing vault.
class WelcomeViewModel {
  WelcomeViewModel({required this.vaultUseCase});

  final VaultUseCase vaultUseCase;

  /// Lets the user choose an existing file. Returns false when cancelled.
  Future<bool> importExistingVault() {
    return vaultUseCase.importExistingVault();
  }

  /// Uses again a vault of the private storage: the unlock screen follows.
  Future<void> reopenDeviceVault(VaultFileInfo file) {
    return vaultUseCase.reopenDeviceVault(file);
  }
}
