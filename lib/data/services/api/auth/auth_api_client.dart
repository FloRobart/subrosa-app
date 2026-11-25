import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/data/services/api/api_client.dart';

/// Provides an instance of [AuthApiClient].
final authApiClientProvider = Provider<AuthApiClient>((ref) {
  return AuthApiClient(apiClient: ref.read(apiClientProvider));
});

/// FlorAccess API wrapper using the shared [ApiClient] transport.
class AuthApiClient {
  const AuthApiClient({required this.apiClient});

  final ApiClient apiClient;

  static final String _baseUrl = '${AppConfig.authUrl}/users';

  /// Requests a login code to be sent to the given email.
  /// Returns the token associated with the login code, used in the next step of the login.
  Future<String> requestLoginCode(String email) async {
    final response = await apiClient.request(
      HttpMethod.post,
      '$_baseUrl/login/request',
      authenticated: false,
      body: {'email': email},
    );

    return response.data['token'] as String;
  }

  /// Confirms the login code. Returns the JWT when the code is right.
  Future<String> confirmLoginCode(
    String email,
    String token,
    String secret,
  ) async {
    final response = await apiClient.request(
      HttpMethod.post,
      '$_baseUrl/login/confirm',
      authenticated: false,
      body: {'email': email, 'token': token, 'secret': secret},
    );

    return response.data['jwt'] as String;
  }

  /// Logs the user out of every device.
  Future<void> logout() async {
    await apiClient.request(HttpMethod.post, '$_baseUrl/logout');
  }

  /// Deletes the account of the user, the one of the token, for good.
  Future<void> deleteAccount() async {
    await apiClient.request(HttpMethod.delete, _baseUrl);
  }
}
