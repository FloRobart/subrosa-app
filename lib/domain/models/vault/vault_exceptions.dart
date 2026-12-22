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

/// The browser cannot derive the key of a vault: it has no WebAssembly, refused the
/// memory Argon2 asks for, or its Argon2 failed the self-test (web version only).
class Argon2UnavailableException implements Exception {
  const Argon2UnavailableException();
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

/// The vault file changed since the session last read or wrote it: another writer saved
/// it in between (the autofill window, another KeePass application). Nothing was written.
class VaultFileChangedException implements Exception {
  const VaultFileChangedException(this.path);

  final String path;

  @override
  String toString() => 'VaultFileChangedException($path)';
}

/// The vault file now holds another database, or opens with another master password:
/// its content cannot be merged into the open vault, so the open vault is not written
/// over it. Locking and unlocking again opens what the file holds now.
class VaultFileReplacedException implements Exception {
  const VaultFileReplacedException();
}
