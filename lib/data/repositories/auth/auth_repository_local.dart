import 'package:subrosa_app/config/secure_storage_keys.dart';
import 'package:subrosa_app/data/services/security/secure_storage_service.dart';

/// The values of the login flow, kept in the secure storage of the platform: the
/// token of a pending login code gives a chance to log in, the email is personal data.
class AuthRepositoryLocal {
  const AuthRepositoryLocal(this.secureStorage);

  final SecureStorageService secureStorage;

  /// Saves the email for later use in the login process.
  Future<void> saveEmail(String email) {
    return secureStorage.write(SecureStorageKeys.userEmail, email);
  }

  Future<String?> getEmail() {
    return secureStorage.read(SecureStorageKeys.userEmail);
  }

  /// Forgets the email, once the account it belonged to is deleted.
  Future<void> deleteEmail() {
    return secureStorage.delete(SecureStorageKeys.userEmail);
  }

  /// Saves the token of the login code, needed to confirm the code.
  Future<void> saveLoginToken(String token) {
    return secureStorage.write(SecureStorageKeys.loginToken, token);
  }

  Future<String?> getLoginToken() {
    return secureStorage.read(SecureStorageKeys.loginToken);
  }

  /// Deletes the login token once it has been used, or when the login was abandoned.
  Future<void> deleteLoginToken() {
    return secureStorage.delete(SecureStorageKeys.loginToken);
  }
}
