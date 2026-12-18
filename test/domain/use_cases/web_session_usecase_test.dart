import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/auth/login/login_usecase.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/domain/use_cases/web/web_session_usecase.dart';

import '../../helpers/fake_sync_repository.dart';
import '../../helpers/test_container.dart';

/// The FlorAccess server cannot be reached: the logout fails.
class UnreachableServerLoginUseCase implements LoginUseCase {
  @override
  Future<void> logout() async {
    throw Exception('FlorAccess unreachable');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const masterPassword = 'correct horse battery staple';
  late FakeSyncServer server;

  setUp(() {
    server = FakeSyncServer();
  });

  /// A browser of the web version, logged in, with the synchronisation on.
  Future<ProviderContainer> openBrowser({
    List<Override> overrides = const [],
  }) async {
    final browser = createTestContainer(
      server: server,
      overrides: [appModeProvider.overrideWithValue(AppMode.web), ...overrides],
    );
    await logInAndEnableSync(browser);

    return browser;
  }

  Future<void> createVault(ProviderContainer device) {
    return device
        .read(vaultUseCaseProvider)
        .createVault(masterPassword: masterPassword, security: fastSecurity);
  }

  FakeSyncRepository syncRepositoryOf(ProviderContainer device) {
    return device.read(syncRepositoryProvider) as FakeSyncRepository;
  }

  test(
    'a visit turns the synchronisation on and forgets the previous link',
    () async {
      final browser = await openBrowser();
      final settingsRepository = browser.read(settingsRepositoryProvider);
      await settingsRepository.saveAppSettings(
        const AppSettings(syncPausedByLogout: true),
      );
      syncRepositoryOf(browser).metadata = const SyncMetadata(
        remoteVaultId: 'vault-1',
        lastVersion: 3,
      );

      await browser.read(webSessionUseCaseProvider).startVisit();

      final settings = await settingsRepository.getAppSettings();
      expect(settings.syncEnabled, isTrue);
      expect(settings.syncProposalAnswered, isTrue);
      expect(settings.syncPausedByLogout, isFalse);
      expect(syncRepositoryOf(browser).metadata, const SyncMetadata());
    },
  );

  test(
    'sends a new vault to the server without asking, next to the others',
    () async {
      final application = createTestContainer(server: server);
      await logInAndEnableSync(application);
      await createVault(application);
      expect(
        await application.read(syncUseCaseProvider).synchronize(),
        SyncOutcome.created,
      );

      final browser = await openBrowser();
      await createVault(browser);

      expect(
        await browser.read(syncUseCaseProvider).synchronize(),
        SyncOutcome.created,
      );
      expect(server.vaults, hasLength(2));
    },
  );

  test(
    'a logout forgets the vault of the page, even when the server cannot be told',
    () async {
      final browser = await openBrowser(
        overrides: [
          loginUseCaseProvider.overrideWithValue(
            UnreachableServerLoginUseCase(),
          ),
        ],
      );
      await createVault(browser);
      expect(
        await browser.read(syncUseCaseProvider).synchronize(),
        SyncOutcome.created,
      );
      final webSession = browser.read(webSessionUseCaseProvider);
      await webSession.rememberOpenedVault(server.vaults.keys.single);

      await expectLater(webSession.logout(), throwsException);

      expect(browser.read(vaultSessionProvider).status, VaultStatus.missing);
      expect(syncRepositoryOf(browser).metadata, const SyncMetadata());
      expect(syncRepositoryOf(browser).archivedLinks, isEmpty);
      expect(await webSession.lastOpenedVaultId(), isNull);
      expect(server.vaults, hasLength(1));
    },
  );
}
