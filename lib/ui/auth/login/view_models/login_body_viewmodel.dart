import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/use_cases/auth/login/login_usecase.dart';

/// Provides an instance of [LoginBodyViewModel].
final loginBodyViewModelProvider = Provider<LoginBodyViewModel>((ref) {
  return LoginBodyViewModel(loginUseCase: ref.read(loginUseCaseProvider));
});

/// Provides the email used during the previous login.
final authInitialEmailProvider = FutureProvider<String?>((ref) {
  return ref.read(loginBodyViewModelProvider).getEmail;
});

/// Logic of the login screen.
class LoginBodyViewModel {
  LoginBodyViewModel({required this.loginUseCase});

  final LoginUseCase loginUseCase;

  Future<String?> get getEmail => loginUseCase.getEmail;

  /// Asks a login code. Returns false when the request failed.
  Future<bool> loginRequest(String email) async {
    try {
      await loginUseCase.loginRequest(email);
      return true;
    } catch (error) {
      return false;
    }
  }
}
