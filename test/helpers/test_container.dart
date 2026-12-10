import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/assets.dart';
import 'package:subrosa_app/config/secure_storage_keys.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/autofill/domain_matching_providers.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/data/services/security/biometric_key_store.dart';
import 'package:subrosa_app/data/services/security/biometric_service.dart';
import 'package:subrosa_app/data/services/security/secure_storage_service.dart';
import 'package:subrosa_app/data/services/security/vault_envelope_service.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/vault/vault_security_settings.dart';
import 'package:subrosa_app/domain/use_cases/settings/settings_usecase.dart';
import 'package:subrosa_app/utils/public_suffix_list.dart';

import 'fake_services.dart';
import 'fake_sync_repository.dart';
import 'fake_vault_file_repository.dart';

/// Small key derivation parameters, so that the tests stay fast with the Dart Argon2.
const VaultSecuritySettings fastSecurity = VaultSecuritySettings(
  memoryMebibytes: 8,
  iterations: 1,
  parallelism: 1,
);

/// The public suffix list bundled with the application, parsed once for all the tests.
final PublicSuffixList testPublicSuffixList = PublicSuffixList.parse(
  File(Assets.publicSuffixList).readAsStringSync(),
);

/// A [KdbxService] using the pure Dart Argon2 (no native library in the tests).
KdbxService createTestKdbxService() {
  return KdbxService(KdbxFormat(const PointyCastleArgon2()));
}

/// Small key derivation parameters for the envelope of the synchronisation.
const VaultEnvelopeKdfParameters fastEnvelopeKdf = VaultEnvelopeKdfParameters(
  memoryMebibytes: 8,
  iterations: 1,
  parallelism: 1,
);

/// A [VaultEnvelopeService] using the pure Dart Argon2 with [fastEnvelopeKdf].
VaultEnvelopeService createTestEnvelopeService() {
  return VaultEnvelopeService(
    argon2: const PointyCastleArgon2(),
    kdfParameters: fastEnvelopeKdf,
  );
}

/// A container of providers where the platform is replaced by in-memory fakes.
/// [server] links the device with the other devices of the test, and [overrides]
/// replaces what the test needs on top of that (the launch mode, for example).
ProviderContainer createTestContainer({
  FakeSyncServer? server,
  String? jwt,
  List<Override> overrides = const [],
}) {
  SharedPreferences.setMockInitialValues({});
  final secureStorage = FakeSecureStorageService();
  if (jwt != null) {
    secureStorage.values[SecureStorageKeys.jwtToken] = jwt;
  }

  final container = ProviderContainer(
    overrides: [
      kdbxServiceProvider.overrideWithValue(createTestKdbxService()),
      vaultEnvelopeServiceProvider.overrideWithValue(
        createTestEnvelopeService(),
      ),
      vaultFileRepositoryProvider.overrideWithValue(FakeVaultFileRepository()),
      secureStorageServiceProvider.overrideWithValue(secureStorage),
      biometricServiceProvider.overrideWithValue(FakeBiometricService()),
      biometricKeyStoreProvider.overrideWithValue(FakeBiometricKeyStore()),
      publicSuffixListProvider.overrideWithValue(testPublicSuffixList),
      if (server != null)
        syncRepositoryProvider.overrideWithValue(FakeSyncRepository(server)),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);

  return container;
}

/// Logs the device in with a fake JWT, without turning the synchronisation on.
Future<void> logIn(ProviderContainer container) async {
  await container
      .read(authNotifierProvider.notifier)
      .setAuthenticated(buildFakeJwt());
  await pumpEventQueue();
}

/// Logs the device in with a fake JWT and enables the synchronisation.
Future<void> logInAndEnableSync(ProviderContainer container) async {
  await logIn(container);
  await container
      .read(settingsUseCaseProvider)
      .updateSettings(const AppSettings(syncEnabled: true));
  await pumpEventQueue();
}

/// A JWT accepted by [AuthManager]: three parts, an email and an expiration tomorrow.
String buildFakeJwt({String email = 'test@example.com'}) {
  final header = base64Url.encode(
    utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})),
  );
  final expiration =
      DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/
      1000;
  final payload = base64Url.encode(
    utf8.encode(jsonEncode({'email': email, 'exp': expiration})),
  );

  return '$header.$payload.signature';
}
