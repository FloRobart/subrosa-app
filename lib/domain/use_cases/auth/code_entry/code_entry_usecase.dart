import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository.dart';

/// Provides an instance of [CodeEntryUseCase].
final codeEntryUseCaseProvider = Provider<CodeEntryUseCase>((ref) {
  return CodeEntryUseCase(authRepository: ref.read(authRepositoryProvider));
});

/// Confirmation of the code received by email.
class CodeEntryUseCase {
  CodeEntryUseCase({required this.authRepository});

  final AuthRepository authRepository;

  Future<bool> verifyCode(String code) async {
    try {
      return await authRepository.confirmLoginCode(code);
    } catch (error) {
      throw Exception('Failed to verify code');
    }
  }
}
