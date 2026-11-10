/// The master password (or the biometric key) does not open the file.
class InvalidMasterPasswordException implements Exception {
  const InvalidMasterPasswordException();
}

/// The file is damaged or uses a KeePass feature that the application does not support.
class VaultOpenException implements Exception {
  const VaultOpenException(this.message);

  final String message;

  @override
  String toString() => 'VaultOpenException($message)';
}

/// The user cancelled or failed the biometric authentication.
class BiometricCancelledException implements Exception {
  const BiometricCancelledException();
}

/// The biometric unlock is not configured on this device.
class BiometricUnavailableException implements Exception {
  const BiometricUnavailableException();
}

/// The saved biometric key cannot open the vault any more, for example because the
/// enrolled biometrics or the master password changed: the user has to unlock with the
/// password and enable the biometric unlock again.
class BiometricKeyInvalidatedException implements Exception {
  const BiometricKeyInvalidatedException();
}

/// The account or the folder does not exist anymore.
class VaultObjectNotFoundException implements Exception {
  const VaultObjectNotFoundException(this.uuid);

  final String uuid;
}
