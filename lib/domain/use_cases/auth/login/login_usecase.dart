import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository.dart';

/// Provides an instance of [LoginUseCase].
final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(authRepository: ref.read(authRepositoryProvider));
});

/// Login request of the FlorAccess account: a code is sent by email.
class LoginUseCase {
  LoginUseCase({required this.authRepository});

  final AuthRepository authRepository;

  Future<String?> get getEmail => authRepository.getEmail();

  Future<void> loginRequest(String email) {
    return authRepository.requestLoginCode(email);
  }

  /// A login code requested during a previous launch cannot be confirmed any more:
  /// its token is forgotten at startup.
  Future<void> discardPendingLogin() {
    return authRepository.discardLoginToken();
  }

  Future<void> logout() {
    return authRepository.logout();
  }
}
