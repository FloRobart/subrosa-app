import 'package:subrosa_app/data/services/api/auth/auth_api_client.dart';

class AuthRepositoryRemote {
  const AuthRepositoryRemote({required this.authApiClient});

  final AuthApiClient authApiClient;

  /// Requests a login code to be sent to the email of the user.
  /// Returns the token associated with the login code.
  Future<String> requestLoginCode(String email) {
    return authApiClient.requestLoginCode(email);
  }

  /// Confirms the login code and retrieves the JWT.
  Future<String> confirmLoginCode(String email, String token, String secret) {
    return authApiClient.confirmLoginCode(email, token, secret);
  }

  /// Logs the user out of every device and application.
  Future<void> logout() {
    return authApiClient.logout();
  }

  /// Deletes the account of the user on FlorAccess, for every application.
  Future<void> deleteAccount() {
    return authApiClient.deleteAccount();
  }
}
