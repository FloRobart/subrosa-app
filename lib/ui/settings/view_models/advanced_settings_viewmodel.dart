import 'package:flutter/material.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/domain/models/vault/vault_security_settings.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// ViewModel of the advanced KeePass settings form.
class AdvancedSettingsViewModel extends ChangeNotifier {
  AdvancedSettingsViewModel({required this.vaultUseCase}) {
    final current = vaultUseCase.getSecuritySettings();
    keyDerivation = current.keyDerivation;
    cipher = current.cipher;
    memoryController = TextEditingController(
      text: '${current.memoryMebibytes}',
    );
    iterationsController = TextEditingController(text: '${current.iterations}');
    parallelismController = TextEditingController(
      text: '${current.parallelism}',
    );
    aesRoundsController = TextEditingController(
      text: '${current.aesKdfRounds}',
    );
  }

  final VaultUseCase vaultUseCase;

  late KeyDerivationKind keyDerivation;
  late VaultCipher cipher;
  late final TextEditingController memoryController;
  late final TextEditingController iterationsController;
  late final TextEditingController parallelismController;
  late final TextEditingController aesRoundsController;

  bool get usesArgon2 => keyDerivation != KeyDerivationKind.aesKdf;

  bool get usesNativeArgon2 => vaultUseCase.usesNativeArgon2;

  void selectKeyDerivation(KeyDerivationKind kind) {
    keyDerivation = kind;
    notifyListeners();
  }

  void selectCipher(VaultCipher newCipher) {
    cipher = newCipher;
    notifyListeners();
  }

  /// Restores the recommended values.
  void resetToDefaults() {
    const defaults = VaultSecuritySettings();
    keyDerivation = defaults.keyDerivation;
    cipher = defaults.cipher;
    memoryController.text = '${defaults.memoryMebibytes}';
    iterationsController.text = '${defaults.iterations}';
    parallelismController.text = '${defaults.parallelism}';
    aesRoundsController.text = '${defaults.aesKdfRounds}';
    notifyListeners();
  }

  /// Error message of a numeric field, null when its value is within the limits.
  String? validateRange(String? value, int minimum, int maximum) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null) {
      return 'Nombre entier attendu';
    }
    if (number < minimum || number > maximum) {
      return 'Entre $minimum et $maximum';
    }

    return null;
  }

  String? validateMemory(String? value) => validateRange(
    value,
    Constantes.minKdfMemoryMebibytes,
    Constantes.maxKdfMemoryMebibytes,
  );

  String? validateIterations(String? value) => validateRange(
    value,
    Constantes.minKdfIterations,
    Constantes.maxKdfIterations,
  );

  String? validateParallelism(String? value) => validateRange(
    value,
    Constantes.minKdfParallelism,
    Constantes.maxKdfParallelism,
  );

  String? validateAesRounds(String? value) => validateRange(
    value,
    Constantes.minAesKdfRounds,
    Constantes.maxAesKdfRounds,
  );

  VaultSecuritySettings buildSettings() {
    return VaultSecuritySettings(
      keyDerivation: keyDerivation,
      memoryMebibytes: int.parse(memoryController.text.trim()),
      iterations: int.parse(iterationsController.text.trim()),
      parallelism: int.parse(parallelismController.text.trim()),
      aesKdfRounds: int.parse(aesRoundsController.text.trim()),
      cipher: cipher,
    );
  }

  /// True when the Argon2 memory asked is high enough to fail on a phone with little
  /// memory: the user confirms first.
  bool get needsMemoryConfirmation {
    if (!usesArgon2) {
      return false;
    }

    final memory = int.tryParse(memoryController.text.trim()) ?? 0;
    return memory > Constantes.kdfMemoryConfirmationMebibytes;
  }

  /// Throws [InvalidMasterPasswordException] when the password is wrong.
  Future<void> apply(String masterPassword) {
    return vaultUseCase.updateSecuritySettings(
      buildSettings(),
      masterPassword: masterPassword,
    );
  }

  @override
  void dispose() {
    memoryController.dispose();
    iterationsController.dispose();
    parallelismController.dispose();
    aesRoundsController.dispose();
    super.dispose();
  }
}
