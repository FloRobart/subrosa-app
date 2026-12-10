import 'dart:io';

import 'package:flutter_autofill_service/flutter_autofill_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/security/biometric_service.dart';
import 'package:subrosa_app/domain/use_cases/autofill/autofill_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// Provides an instance of [SettingsViewModel].
final settingsViewModelProvider = Provider<SettingsViewModel>((ref) {
  return SettingsViewModel(
    vaultUseCase: ref.read(vaultUseCaseProvider),
    autofillUseCase: ref.read(autofillUseCaseProvider),
  );
});

/// Provides whether the device can authenticate with biometrics.
final biometricAvailabilityProvider = FutureProvider<bool>((ref) {
  return ref.read(biometricServiceProvider).isAvailable();
});

/// Provides the state of the Android autofill service, refreshed when asked.
final autofillStatusProvider = FutureProvider<AutofillServiceStatus>((ref) {
  if (!Platform.isAndroid) {
    return AutofillServiceStatus.unsupported;
  }

  return ref.read(autofillUseCaseProvider).getStatus();
});

/// Actions of the settings screen that go beyond saving a preference.
class SettingsViewModel {
  SettingsViewModel({
    required this.vaultUseCase,
    required this.autofillUseCase,
  });

  final VaultUseCase vaultUseCase;
  final AutofillUseCase autofillUseCase;

  bool get isAndroid => Platform.isAndroid;

  bool get isWindows => Platform.isWindows;

  /// Throws [InvalidMasterPasswordException] when the password is wrong.
  Future<void> enableBiometrics(String masterPassword) {
    return vaultUseCase.enableBiometricUnlock(masterPassword: masterPassword);
  }

  /// Throws [InvalidMasterPasswordException] when the password is wrong.
  Future<void> disableBiometrics(String masterPassword) {
    return vaultUseCase.disableBiometricUnlock(masterPassword: masterPassword);
  }

  Future<void> changeMasterPassword(
    String currentPassword,
    String newPassword,
  ) {
    return vaultUseCase.changeMasterPassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  /// Returns false when the user cancelled the save dialog.
  /// Throws [InvalidMasterPasswordException] when the password is wrong.
  Future<bool> exportVault(String masterPassword) {
    return vaultUseCase.exportVault(masterPassword: masterPassword);
  }

  /// True when [changeFile] needs the master password: it ends the biometric unlock.
  Future<bool> changeFileNeedsMasterPassword() {
    return vaultUseCase.forgettingVaultEndsBiometricUnlock();
  }

  /// Keeps the file on the device and goes back to the welcome screen.
  /// Throws [InvalidMasterPasswordException] when the password was needed and is wrong.
  Future<void> changeFile({String? masterPassword}) {
    return vaultUseCase.forgetVault(masterPassword: masterPassword);
  }

  /// Deletes the file from the device and goes back to the welcome screen.
  /// Throws [InvalidMasterPasswordException] when the password is wrong.
  Future<void> deleteVault(String masterPassword) {
    return vaultUseCase.deleteVault(masterPassword: masterPassword);
  }

  Future<bool> enableAutofill() => autofillUseCase.enable();

  Future<void> disableAutofill() => autofillUseCase.disable();
}
