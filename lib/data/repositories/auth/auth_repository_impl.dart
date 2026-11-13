import 'package:subrosa_app/data/repositories/auth/auth_repository.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository_local.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository_remote.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required this.remote,
    required this.local,
    required this.globalAuthNotifier,
  });

  final AuthRepositoryRemote remote;
  final AuthRepositoryLocal local;
  final AuthManager globalAuthNotifier;

  /// Requests a login code for the given email, saves the email and the token locally.
  /// Throws [SecureStorageUnavailableException] when the values cannot be kept.
  @override
  Future<void> requestLoginCode(String email) async {
    try {
      await local.saveEmail(email);
      final token = await remote.requestLoginCode(email);
      await local.saveLoginToken(token);
    } on SecureStorageUnavailableException {
      /* The screen explains what is missing on the computer */
      rethrow;
    } catch (error) {
      throw Exception('Failed to request login code');
    }
  }

  /// Confirms the login code, retrieves the JWT and updates the global auth state.
  /// Throws [SecureStorageUnavailableException] when the JWT cannot be kept.
  @override
  Future<bool> confirmLoginCode(String secret) async {
    try {
      final email = await local.getEmail() ?? '';
      final token = await local.getLoginToken() ?? '';
      final jwt = await remote.confirmLoginCode(email, token, secret);
      await globalAuthNotifier.setAuthenticated(jwt);

      /* Useless once the user is logged in. It is kept after a wrong code, so that the user can try again */
      await local.deleteLoginToken();

      return true;
    } on SecureStorageUnavailableException {
      rethrow;
    } catch (_) {
      throw Exception('Failed to confirm login code');
    }
  }

  @override
  Future<String?> getEmail() {
    return local.getEmail();
  }

  @override
  Future<void> discardLoginToken() {
    return local.deleteLoginToken();
  }

  /// Logs out of every device. The local state is cleared even if the server cannot be reached.
  @override
  Future<void> logout() async {
    try {
      await remote.logout();
    } finally {
      await globalAuthNotifier.logout();
    }
  }
}
