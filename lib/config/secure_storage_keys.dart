/// Keys of the values stored in the secure storage of the platform (Keystore on Android).
class SecureStorageKeys {
  SecureStorageKeys._();

  /// Composite key of the vault, saved only when the biometric unlock is enabled.
  static const String biometricVaultKey = 'biometric_vault_key';

  /// JWT of the FlorAccess account.
  static const String jwtToken = 'jwt';

  /// Email of the FlorAccess account, typed at login.
  static const String userEmail = 'user_email';

  /// Token of a pending login code, deleted once the code is confirmed or abandoned.
  static const String loginToken = 'login_token';

  /// Random key of the cache of the icons of the websites: it encrypts the icons and
  /// hides the names of the websites in the names of the cache files.
  static const String websiteIconsCacheKey = 'website_icons_cache_key';
}
