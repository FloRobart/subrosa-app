import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';

final _logger = Logger('LoginUseCase');

/// Provides an instance of [LoginUseCase].
final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(authRepository: ref.read(authRepositoryProvider));
});

/// Login request of the FlorAccess account: a code is sent by email.
class LoginUseCase {
  LoginUseCase({required this.authRepository});

  final AuthRepository authRepository;

  Future<String?> get getEmail => authRepository.getEmail();

  /// Throws [SecureStorageUnavailableException] when the login values cannot be kept.
  Future<void> loginRequest(String email) {
    return authRepository.requestLoginCode(email);
  }

  /// A login code requested during a previous launch cannot be confirmed any more:
  /// its token is forgotten at startup. A secure storage that cannot be reached holds
  /// nothing to forget, and must not stop the application from starting.
  Future<void> discardPendingLogin() async {
    try {
      await authRepository.discardLoginToken();
    } on SecureStorageUnavailableException catch (error) {
      _logger.warning('Pending login token not discarded: $error');
    }
  }

  Future<void> logout() {
    return authRepository.logout();
  }
}
