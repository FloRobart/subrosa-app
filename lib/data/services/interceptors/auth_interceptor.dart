import 'package:dio/dio.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';

/// Dio interceptor that injects the bearer token of the FlorAccess account.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.authNotifier});

  final AuthManager authNotifier;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    /* If the request does not require authentication,
       we can skip adding the Authorization header. */
    final requiresAuth = options.extra['authenticated'] != false;
    if (!requiresAuth) {
      handler.next(options);
      return;
    }

    if (options.headers.containsKey('Authorization')) {
      handler.next(options);
      return;
    }

    /* If the user is not authenticated, we reject the request with an error. */
    if (!authNotifier.isAuthenticated) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: 'AuthInterceptor: User not authenticated',
        ),
      );
      return;
    }

    final token = authNotifier.getJwt;
    if (token == null) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: 'AuthInterceptor: JWT NULL',
        ),
      );
      return;
    }

    options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  /// A 401 on an authenticated request means the token expired or was revoked: the
  /// account is logged out so that the screens stop pretending it is connected.
  @override
  Future<void> onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final requiresAuth = error.requestOptions.extra['authenticated'] != false;
    if (requiresAuth && error.response?.statusCode == 401) {
      await authNotifier.logout();
    }

    handler.next(error);
  }
}
