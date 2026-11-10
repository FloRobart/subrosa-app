import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// Provides an instance of [CreateVaultViewModel].
final createVaultViewModelProvider = Provider<CreateVaultViewModel>((ref) {
  return CreateVaultViewModel(vaultUseCase: ref.read(vaultUseCaseProvider));
});

/// Logic of the vault creation form.
class CreateVaultViewModel {
  CreateVaultViewModel({required this.vaultUseCase});

  final VaultUseCase vaultUseCase;

  /// Error shown under the password field, null when the password is acceptable.
  String? validatePassword(String? password) {
    if (password == null || password.length < Constantes.minMasterPasswordLength) {
      return 'Au moins ${Constantes.minMasterPasswordLength} caractères';
    }

    return null;
  }

  String? validateConfirmation(String password, String? confirmation) {
    if (confirmation != password) {
      return 'Les deux mots de passe sont différents';
    }

    return null;
  }

  Future<void> createVault(String masterPassword) {
    return vaultUseCase.createVault(masterPassword: masterPassword);
  }
}
