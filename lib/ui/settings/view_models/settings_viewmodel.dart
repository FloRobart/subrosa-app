import 'package:flutter_autofill_service/flutter_autofill_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/data/services/security/biometric_service.dart';
import 'package:subrosa_app/domain/use_cases/autofill/autofill_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/domain/use_cases/web/web_session_usecase.dart';
import 'package:subrosa_app/utils/platform_info.dart';

/// Provides an instance of [SettingsViewModel].
final settingsViewModelProvider = Provider<SettingsViewModel>((ref) {
  final isWeb = ref.read(appModeProvider) == AppMode.web;

  return SettingsViewModel(
    vaultUseCase: ref.read(vaultUseCaseProvider),
    autofillUseCase: ref.read(autofillUseCaseProvider),
    webSessionUseCase: isWeb ? ref.read(webSessionUseCaseProvider) : null,
  );
});

/// Provides whether the device can authenticate with biometrics.
final biometricAvailabilityProvider = FutureProvider<bool>((ref) {
  return ref.read(biometricServiceProvider).isAvailable();
});

/// Provides the state of the Android autofill service, refreshed when asked.
final autofillStatusProvider = FutureProvider<AutofillServiceStatus>((ref) {
  if (!PlatformInfo.isAndroid) {
    return AutofillServiceStatus.unsupported;
  }

  return ref.read(autofillUseCaseProvider).getStatus();
});

/// Actions of the settings screen that go beyond saving a preference.
class SettingsViewModel {
  SettingsViewModel({
    required this.vaultUseCase,
    required this.autofillUseCase,
    this.webSessionUseCase,
  });

  final VaultUseCase vaultUseCase;
  final AutofillUseCase autofillUseCase;

  /// The visits of the web version, null in the applications.
  final WebSessionUseCase? webSessionUseCase;

  /// True in the web version, where the vault comes from the server and lives in the
  /// page: no biometrics, no icons of the websites, no file of the device.
  bool get isWeb => webSessionUseCase != null;

  bool get isAndroid => PlatformInfo.isAndroid;

  bool get isWindows => PlatformInfo.isWindows;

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

  /// Keeps the file on the device and goes back to the welcome screen. The web version
  /// forgets the vault of the page with its link to the server, and goes back to the
  /// vaults of the account.
  /// Throws [InvalidMasterPasswordException] when the password was needed and is wrong.
  Future<void> changeFile({String? masterPassword}) {
    final webSession = webSessionUseCase;
    if (webSession != null) {
      return webSession.forgetVault();
    }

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
