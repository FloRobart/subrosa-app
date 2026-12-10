import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/config/secure_storage_keys.dart';
import 'package:subrosa_app/data/services/security/secure_storage_service.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';

final _logger = Logger('AuthManager');

/// The authentication states of the FlorAccess account.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Provides the [AuthManager] holding the global authentication state.
final authNotifierProvider = NotifierProvider<AuthManager, AuthStatus>(
  AuthManager.new,
);

/// Global authentication state. The JWT lives in the secure storage of the platform,
/// not in the shared preferences, because it gives access to the synchronised vault.
class AuthManager extends Notifier<AuthStatus> {
  String? _jwt;
  String? _email;

  @override
  AuthStatus build() {
    _init();
    return AuthStatus.unknown;
  }

  /// Loads the JWT saved during a previous launch. An expired token is deleted. When
  /// the secure storage cannot be reached (Linux without a keyring), the user is simply
  /// not logged in: the application starts anyway, the vault does not need the storage.
  Future<void> _init() async {
    try {
      _jwt = await ref
          .read(secureStorageServiceProvider)
          .read(SecureStorageKeys.jwtToken);
    } on SecureStorageUnavailableException catch (error) {
      _logger.warning('JWT unreadable, starting logged out: $error');
      _jwt = null;
    }
    if (!ref.mounted) {
      return;
    }

    if (_jwt != null && expireIn > 0) {
      _email = _getEmailFromJwt();
      state = AuthStatus.authenticated;
      return;
    }

    if (_jwt != null) {
      await logout();
      return;
    }

    state = AuthStatus.unauthenticated;
  }

  String? get getJwt => _jwt;

  /// True at startup, while the token saved during a previous launch is being read.
  bool get isReadingSavedToken => state == AuthStatus.unknown;

  String? get getEmail => _email;

  bool get isAuthenticated {
    return state == AuthStatus.authenticated && _jwt != null && expireIn > 0;
  }

  /// Seconds left before the JWT expires, 0 when there is no valid JWT.
  int get expireIn {
    final payload = _decodePayload();
    if (payload == null || !payload.containsKey('exp')) {
      return 0;
    }

    final expiration = payload['exp'] as int;
    final currentTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return expiration - currentTime;
  }

  /// Forgets the JWT and switches to the unauthenticated state. The token in memory is
  /// dropped even when the storage cannot be reached: it could not be read again anyway.
  Future<void> logout() async {
    try {
      await ref
          .read(secureStorageServiceProvider)
          .delete(SecureStorageKeys.jwtToken);
    } on SecureStorageUnavailableException catch (error) {
      _logger.warning('JWT not deleted from the secure storage: $error');
    }
    if (!ref.mounted) {
      return;
    }

    _jwt = null;
    _email = null;
    state = AuthStatus.unauthenticated;
  }

  /// Saves the JWT and switches to the authenticated state.
  /// Throws [SecureStorageUnavailableException] when the token cannot be kept: a login
  /// that would be forgotten at the next launch is refused rather than half done.
  Future<void> setAuthenticated(String jwt) async {
    await ref
        .read(secureStorageServiceProvider)
        .write(SecureStorageKeys.jwtToken, jwt);
    _jwt = jwt;
    _email = _getEmailFromJwt();
    state = AuthStatus.authenticated;
  }

  String? _getEmailFromJwt() {
    final payload = _decodePayload();
    if (payload == null) {
      return null;
    }

    return payload['email'] as String?;
  }

  /// The claims of the JWT, null when the token is malformed.
  Map<String, dynamic>? _decodePayload() {
    final jwt = _jwt;
    if (jwt == null) {
      return null;
    }

    final parts = jwt.split('.');
    if (parts.length != 3) {
      return null;
    }

    try {
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } on FormatException {
      return null;
    }
  }
}
