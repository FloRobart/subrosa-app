import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository_impl.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository_local.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository_remote.dart';
import 'package:subrosa_app/data/services/api/auth/auth_api_client.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/security/secure_storage_service.dart';

/// Provides an instance of [AuthRepository].
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final remote = AuthRepositoryRemote(
    authApiClient: ref.read(authApiClientProvider),
  );
  final local = AuthRepositoryLocal(ref.read(secureStorageServiceProvider));
  final globalAuthNotifier = ref.read(authNotifierProvider.notifier);

  return AuthRepositoryImpl(
    remote: remote,
    local: local,
    globalAuthNotifier: globalAuthNotifier,
  );
});

/// Repository interface for the FlorAccess account.
abstract class AuthRepository {
  Future<void> requestLoginCode(String email);
  Future<bool> confirmLoginCode(String secret);
  Future<String?> getEmail();

  /// Forgets a login code that was requested but never confirmed.
  Future<void> discardLoginToken();
  Future<void> logout();

  /// Deletes the account on FlorAccess, then forgets it on the device.
  Future<void> deleteAccount();
}
