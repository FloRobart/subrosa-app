import 'dart:async';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kdbx/kdbx.dart';
import 'package:path/path.dart' as path;
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/data/services/security/biometric_key_store.dart';
import 'package:subrosa_app/data/services/security/vault_envelope_service.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/settings/settings_usecase.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

import '../../helpers/fake_services.dart';
import '../../helpers/fake_sync_repository.dart';
import '../../helpers/fake_vault_file_repository.dart';
import '../../helpers/test_container.dart';

void main() {
  const masterPassword = 'correct horse battery staple';
  late FakeSyncServer server;
  late ProviderContainer deviceA;
  late ProviderContainer deviceB;

  setUp(() async {
    server = FakeSyncServer();
    deviceA = createTestContainer(server: server);
    deviceB = createTestContainer(server: server);
    await logInAndEnableSync(deviceA);
    await logInAndEnableSync(deviceB);
  });

  EntryUseCase entries(ProviderContainer device) =>
      device.read(entryUseCaseProvider);
  SyncUseCase sync(ProviderContainer device) =>
      device.read(syncUseCaseProvider);

  /// Runs [action] at [offset] from now, so that the modification dates are ordered.
  Future<T> at<T>(Duration offset, Future<T> Function() action) {
    final instant = DateTime.now().toUtc().add(offset);
    return withClock(Clock.fixed(instant), action);
  }

  EntryDraft draft(
    String groupUuid, {
    String title = 'Site',
    String password = 'initial',
  }) {
    return EntryDraft(
      title: title,
      username: 'user',
      password: password,
      url: 'https://site.example.com',
      notes: '',
      groupUuid: groupUuid,
    );
  }

  Future<String> createVaultOnA() async {
    await deviceA
        .read(vaultUseCaseProvider)
        .createVault(masterPassword: masterPassword, security: fastSecurity);
    return entries(deviceA).getGroupContent(null).group.uuid;
  }

  /// Copies another vault, with the same master password, next to [besideFile] in the
  /// private storage of [device]: a second vault of the user on that device.
  Future<VaultFileInfo> copyAnotherVaultTo(
    ProviderContainer device,
    VaultFileInfo besideFile,
  ) async {
    final kdbxService = createTestKdbxService();
    final otherVault = kdbxService.create(
      databaseName: 'Other vault',
      credentials: KdbxService.buildCredentials(masterPassword),
      security: fastSecurity,
    );
    final otherVaultBytes = await kdbxService.save(otherVault);

    const otherName = 'other_vault.kdbx';
    final otherFile = VaultFileInfo(
      path: besideFile.path.replaceFirst(besideFile.name, otherName),
      name: otherName,
      isExternal: false,
    );
    final filesOfDevice =
        device.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;
    filesOfDevice.files[otherFile.path] = otherVaultBytes;

    return otherFile;
  }

  /// Opens [file] on [device] and unlocks it, like the welcome screen does.
  Future<void> openOn(ProviderContainer device, VaultFileInfo file) async {
    await device.read(vaultUseCaseProvider).reopenDeviceVault(file);
    await device.read(vaultUseCaseProvider).unlock(masterPassword);
  }

  test(
    'merges the changes of two devices and keeps the most recent password',
    () async {
      /* Device A creates the vault and sends it to the server */
      final root = await createVaultOnA();
      final site = await at(
        const Duration(hours: 1),
        () => entries(deviceA).createEntry(draft(root)),
      );
      expect(await sync(deviceA).synchronize(), SyncOutcome.created);
      expect(server.vaults.values.single.version, 1);

      /* Device B downloads the vault from the server */
      final remote = (await sync(deviceB).listRemoteVaults()).single;
      await sync(deviceB).adoptRemoteVault(remote, masterPassword);
      expect(entries(deviceB).getAllEntries().single.title, 'Site');

      /* Device B changes the password, then sends it: version 2 */
      await at(const Duration(hours: 2), () {
        return entries(
          deviceB,
        ).updateEntry(site.uuid, draft(root, password: 'changed on B'));
      });
      expect(await sync(deviceB).synchronize(), SyncOutcome.uploaded);
      expect(server.vaults.values.single.version, 2);

      /* Device A adds another account without knowing: its synchronisation merges both */
      await at(const Duration(hours: 3), () {
        return entries(
          deviceA,
        ).createEntry(draft(root, title: 'Other', password: 'other'));
      });
      expect(await sync(deviceA).synchronize(), SyncOutcome.merged);
      expect(server.vaults.values.single.version, 3);
      expect(
        entries(deviceA).getEntryDetails(site.uuid)!.password,
        'changed on B',
      );
      expect(
        entries(deviceA).getAllEntries().map((entry) => entry.title),
        containsAll(['Site', 'Other']),
      );

      /* Device B gets the new account in turn, and has nothing to send back */
      expect(await sync(deviceB).synchronize(), SyncOutcome.downloaded);
      expect(server.vaults.values.single.version, 3);
      expect(
        entries(deviceB).getAllEntries().map((entry) => entry.title),
        containsAll(['Site', 'Other']),
      );
      expect(
        entries(deviceB).getEntryDetails(site.uuid)!.password,
        'changed on B',
      );

      /* Nothing changed since: nothing is sent */
      expect(await sync(deviceB).synchronize(), SyncOutcome.upToDate);
      expect(deviceB.read(syncStateProvider).status, SyncStatus.idle);
    },
  );

  test(
    'a password changed on both devices keeps the most recent change',
    () async {
      final root = await createVaultOnA();
      final site = await at(
        const Duration(hours: 1),
        () => entries(deviceA).createEntry(draft(root)),
      );
      await sync(deviceA).synchronize();
      await sync(deviceB).adoptRemoteVault(
        (await sync(deviceB).listRemoteVaults()).single,
        masterPassword,
      );

      /* A changes first, B changes later, A sends first */
      await at(const Duration(hours: 2), () {
        return entries(
          deviceA,
        ).updateEntry(site.uuid, draft(root, password: 'older change on A'));
      });
      await at(const Duration(hours: 3), () {
        return entries(
          deviceB,
        ).updateEntry(site.uuid, draft(root, password: 'newer change on B'));
      });
      expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);
      expect(await sync(deviceB).synchronize(), SyncOutcome.merged);
      expect(await sync(deviceA).synchronize(), SyncOutcome.downloaded);

      expect(
        entries(deviceA).getEntryDetails(site.uuid)!.password,
        'newer change on B',
      );
      expect(
        entries(deviceB).getEntryDetails(site.uuid)!.password,
        'newer change on B',
      );
    },
  );

  test('refuses a server that went back to an older version', () async {
    final root = await createVaultOnA();
    final site = await at(
      const Duration(hours: 1),
      () => entries(deviceA).createEntry(draft(root)),
    );
    await sync(deviceA).synchronize();
    await at(const Duration(hours: 2), () {
      return entries(
        deviceA,
      ).updateEntry(site.uuid, draft(root, password: 'changed'));
    });
    expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);
    expect(server.vaults.values.single.version, 2);

    /* The server is restored from an old backup, or an old file is replayed */
    server.vaults.values.single.version = 1;

    expect(await sync(deviceA).synchronize(), SyncOutcome.skipped);
    final state = deviceA.read(syncStateProvider);
    expect(state.status, SyncStatus.error);
    expect(state.errorMessage, contains('plus ancienne'));
  });

  test(
    'reports an error instead of staying on syncing when the remote file is damaged',
    () async {
      final root = await createVaultOnA();
      await at(
        const Duration(hours: 1),
        () => entries(deviceA).createEntry(draft(root)),
      );
      await sync(deviceA).synchronize();
      await sync(deviceB).adoptRemoteVault(
        (await sync(deviceB).listRemoteVaults()).single,
        masterPassword,
      );

      final stored = server.vaults.values.single;
      stored.bytes = Uint8List.fromList(List.filled(64, 1));
      stored.version++;

      expect(await sync(deviceB).synchronize(), SyncOutcome.skipped);
      final state = deviceB.read(syncStateProvider);
      expect(state.status, SyncStatus.error);
      expect(state.errorMessage, contains('illisible'));
    },
  );

  test('refuses a remote file larger than the accepted size', () async {
    final root = await createVaultOnA();
    await at(
      const Duration(hours: 1),
      () => entries(deviceA).createEntry(draft(root)),
    );
    await sync(deviceA).synchronize();
    await sync(deviceB).adoptRemoteVault(
      (await sync(deviceB).listRemoteVaults()).single,
      masterPassword,
    );

    final stored = server.vaults.values.single;
    stored.bytes = Uint8List(Constantes.maxVaultSizeBytes + 1);
    stored.version++;

    expect(await sync(deviceB).synchronize(), SyncOutcome.skipped);
    final state = deviceB.read(syncStateProvider);
    expect(state.status, SyncStatus.error);
    expect(state.errorMessage, contains('taille'));
  });

  test(
    'a change saved during the upload stays pending and is sent next',
    () async {
      final root = await createVaultOnA();
      final site = await at(
        const Duration(hours: 1),
        () => entries(deviceA).createEntry(draft(root)),
      );
      await sync(deviceA).synchronize();
      await at(const Duration(hours: 2), () {
        return entries(
          deviceA,
        ).updateEntry(site.uuid, draft(root, password: 'first change'));
      });

      /* The upload of the first change is held on the network while a second change is saved */
      server.uploadGate = Completer<void>();
      final upload = sync(deviceA).synchronize();
      await pumpEventQueue();
      await at(const Duration(hours: 3), () {
        return entries(
          deviceA,
        ).createEntry(draft(root, title: 'Saved meanwhile'));
      });
      server.uploadGate!.complete();
      expect(await upload, SyncOutcome.uploaded);

      final metadata = await deviceA.read(syncRepositoryProvider).getMetadata();
      expect(
        metadata.hasLocalChanges,
        isTrue,
        reason: 'the second change is not on the server',
      );
      server.uploadGate = null;
      expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);

      await sync(deviceB).adoptRemoteVault(
        (await sync(deviceB).listRemoteVaults()).single,
        masterPassword,
      );
      expect(
        entries(deviceB).getAllEntries().map((entry) => entry.title),
        containsAll(['Site', 'Saved meanwhile']),
      );
    },
  );

  group('A failure waiting for the user', () {
    /// The server goes back to an older version: the synchronisation of A stops until
    /// the user looks at it.
    Future<void> rollBackServerOfA() async {
      final root = await createVaultOnA();
      await at(
        const Duration(hours: 1),
        () => entries(deviceA).createEntry(draft(root)),
      );
      await sync(deviceA).synchronize();
      await at(const Duration(hours: 2), () {
        return entries(deviceA).createEntry(draft(root, title: 'Other'));
      });
      expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);
      server.vaults.values.single.version = 1;

      expect(await sync(deviceA).synchronize(), SyncOutcome.skipped);
      expect(deviceA.read(syncStateProvider).status, SyncStatus.error);
    }

    test(
      'stays shown when a screen refreshes the state, like the account screen',
      () async {
        await rollBackServerOfA();

        await sync(deviceA).refreshState();

        final state = deviceA.read(syncStateProvider);
        expect(state.status, SyncStatus.error);
        expect(state.errorMessage, contains('plus ancienne'));
      },
    );

    test('goes away once a synchronisation gets through', () async {
      await rollBackServerOfA();
      server.vaults.values.single.version = 2;

      expect(await sync(deviceA).synchronize(), SyncOutcome.upToDate);

      final state = deviceA.read(syncStateProvider);
      expect(state.status, SyncStatus.idle);
      expect(state.errorMessage, isNull);
    });

    test('goes away when the vault is unlinked from the server', () async {
      await rollBackServerOfA();

      await sync(deviceA).unlinkRemoteVault();

      final state = deviceA.read(syncStateProvider);
      expect(state.status, SyncStatus.idle);
      expect(state.errorMessage, isNull);
    });

    test('goes away when the synchronisation is turned off', () async {
      await rollBackServerOfA();

      await deviceA
          .read(settingsUseCaseProvider)
          .updateSettings(const AppSettings());
      await sync(deviceA).refreshState();

      expect(deviceA.read(syncStateProvider).status, SyncStatus.disabled);
    });

    test('goes away when the device leaves the file for another one', () async {
      await rollBackServerOfA();

      await deviceA.read(vaultUseCaseProvider).forgetVault();

      final state = deviceA.read(syncStateProvider);
      expect(state.status.waitsForUser, isFalse);
      expect(state.errorMessage, isNull);
    });
  });

  group('A session that ended by itself', () {
    /// What the startup does with an expired token, and the client with a refused one.
    Future<void> endSessionOfA() =>
        deviceA.read(authNotifierProvider.notifier).logout();

    test('asks to log in again once the token expired', () async {
      await createVaultOnA();
      await sync(deviceA).synchronize();

      await endSessionOfA();
      expect(await sync(deviceA).synchronize(), SyncOutcome.skipped);

      final status = deviceA.read(syncStateProvider).status;
      expect(status, SyncStatus.needsLogin);
      expect(status.waitsForUser, isTrue);
      expect(
        status.isFailure,
        isFalse,
        reason: 'a new login ends it, not a synchronisation',
      );
    });

    test('asks to log in again once the server refused the token', () async {
      await createVaultOnA();
      await sync(deviceA).synchronize();
      server.refuseToken = endSessionOfA;

      expect(await sync(deviceA).synchronize(), SyncOutcome.skipped);

      expect(deviceA.read(syncStateProvider).status, SyncStatus.needsLogin);
    });

    test('asks nothing while the synchronisation is off', () async {
      await createVaultOnA();
      await deviceA
          .read(settingsUseCaseProvider)
          .updateSettings(const AppSettings());

      await endSessionOfA();
      await sync(deviceA).refreshState();

      expect(deviceA.read(syncStateProvider).status, SyncStatus.disabled);
    });
  });

  group('Different master passwords', () {
    const passwordB = 'password chosen on B';

    Future<void> shareVaultAndChangePasswordOnB() async {
      final root = await createVaultOnA();
      await at(
        const Duration(hours: 1),
        () => entries(deviceA).createEntry(draft(root)),
      );
      await sync(deviceA).synchronize();
      await sync(deviceB).adoptRemoteVault(
        (await sync(deviceB).listRemoteVaults()).single,
        masterPassword,
      );

      await at(const Duration(hours: 2), () {
        return deviceB
            .read(vaultUseCaseProvider)
            .changeMasterPassword(
              currentPassword: masterPassword,
              newPassword: passwordB,
            );
      });
      expect(await sync(deviceB).synchronize(), SyncOutcome.uploaded);
    }

    Future<void> expectOpensWith(
      ProviderContainer device,
      String password, {
      required String not,
    }) async {
      final vault = device.read(vaultUseCaseProvider);
      await vault.lock();
      await expectLater(
        vault.unlock(not),
        throwsA(isA<InvalidMasterPasswordException>()),
      );
      await vault.unlock(password);
      expect(device.read(vaultSessionProvider).status, VaultStatus.unlocked);
    }

    test('asks the remote password, then which password to keep', () async {
      await shareVaultAndChangePasswordOnB();

      await expectLater(
        sync(deviceA).synchronize(),
        throwsA(isA<SyncRemotePasswordException>()),
      );
      expect(
        deviceA.read(syncStateProvider).status,
        SyncStatus.needsRemotePassword,
      );

      await expectLater(
        sync(deviceA).synchronize(remotePassword: passwordB),
        throwsA(
          isA<SyncPasswordChoiceException>().having(
            (e) => e.remoteKeyIsNewer,
            'remoteKeyIsNewer',
            isTrue,
          ),
        ),
      );
      expect(
        deviceA.read(syncStateProvider).status,
        SyncStatus.needsRemotePassword,
      );
    });

    test(
      'the request of the remote password stays shown until a synchronisation gets through',
      () async {
        await shareVaultAndChangePasswordOnB();
        await expectLater(
          sync(deviceA).synchronize(),
          throwsA(isA<SyncRemotePasswordException>()),
        );

        await sync(deviceA).refreshState();
        expect(
          deviceA.read(syncStateProvider).status,
          SyncStatus.needsRemotePassword,
        );

        final outcome = await sync(
          deviceA,
        ).synchronize(remotePassword: passwordB, keepRemotePassword: true);
        expect(outcome, SyncOutcome.downloaded);
        expect(deviceA.read(syncStateProvider).status, SyncStatus.idle);
      },
    );

    test(
      'adopting the remote password refreshes the file, the backup and the biometric key',
      () async {
        await shareVaultAndChangePasswordOnB();
        await deviceA
            .read(vaultUseCaseProvider)
            .enableBiometricUnlock(masterPassword: masterPassword);
        final keyStore =
            deviceA.read(biometricKeyStoreProvider) as FakeBiometricKeyStore;
        final files =
            deviceA.read(vaultFileRepositoryProvider)
                as FakeVaultFileRepository;
        final file = deviceA.read(vaultSessionProvider).file!;

        final outcome = await sync(
          deviceA,
        ).synchronize(remotePassword: passwordB, keepRemotePassword: true);
        expect(outcome, SyncOutcome.downloaded);

        expect(
          keyStore.storedKey,
          KdbxService.buildCredentials(passwordB).getHash(),
        );
        expect(files.files, isNot(contains(files.backupPathOf(file))));
        await expectOpensWith(deviceA, passwordB, not: masterPassword);

        /* A had nothing to send back: B, whose file is on the server, keeps its password */
        expect(await sync(deviceB).synchronize(), SyncOutcome.upToDate);
        await expectOpensWith(deviceB, passwordB, not: masterPassword);
      },
    );

    test('keeping the local password makes the other device adopt it', () async {
      await shareVaultAndChangePasswordOnB();

      final outcome = await at(const Duration(hours: 3), () {
        return sync(
          deviceA,
        ).synchronize(remotePassword: passwordB, keepRemotePassword: false);
      });
      expect(outcome, SyncOutcome.merged);
      await expectOpensWith(deviceA, masterPassword, not: passwordB);

      /* B now sees a file protected by the password of A, changed more recently */
      await expectLater(
        sync(deviceB).synchronize(),
        throwsA(isA<SyncRemotePasswordException>()),
      );
      await expectLater(
        sync(deviceB).synchronize(remotePassword: masterPassword),
        throwsA(
          isA<SyncPasswordChoiceException>().having(
            (e) => e.remoteKeyIsNewer,
            'remoteKeyIsNewer',
            isTrue,
          ),
        ),
      );
      expect(
        await sync(
          deviceB,
        ).synchronize(remotePassword: masterPassword, keepRemotePassword: true),
        SyncOutcome.downloaded,
      );
      await expectOpensWith(deviceB, masterPassword, not: passwordB);
    });
  });

  group('File changed by another application', () {
    FakeVaultFileRepository filesOf(ProviderContainer device) =>
        device.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;

    /// Adds an account to the file of [device], like KeePassXC would.
    Future<void> addAccountOutsideApp(
      ProviderContainer device,
      String title,
    ) async {
      final files = filesOf(device);
      final path = device.read(vaultSessionProvider).file!.path;
      final kdbxService = createTestKdbxService();
      final kdbxFile = await kdbxService.open(
        files.files[path]!,
        KdbxService.buildCredentials(masterPassword),
      );
      final root = kdbxFile.body.rootGroup;
      final entry = KdbxEntry.create(kdbxFile, root);
      root.addEntry(entry);
      entry.setString(KdbxKeyCommon.TITLE, PlainValue(title));
      files.files[path] = await kdbxService.save(kdbxFile);
    }

    Future<void> useVaultOfServerOnB() async {
      final remote = (await sync(deviceB).listRemoteVaults()).single;
      await sync(deviceB).adoptRemoteVault(remote, masterPassword);
    }

    Iterable<String> titlesOn(ProviderContainer device) =>
        entries(device).getAllEntries().map((entry) => entry.title);

    test('while the vault was locked, is sent after the unlock', () async {
      await createVaultOnA();
      await sync(deviceA).synchronize();
      await useVaultOfServerOnB();

      await deviceA.read(vaultUseCaseProvider).lock();
      await addAccountOutsideApp(deviceA, 'Added in KeePassXC');
      await deviceA.read(vaultUseCaseProvider).unlock(masterPassword);

      expect(await sync(deviceA).synchronize(), SyncOutcome.merged);
      expect(await sync(deviceA).synchronize(), SyncOutcome.upToDate);
      await sync(deviceB).synchronize();
      expect(titlesOn(deviceB), ['Added in KeePassXC']);

      /* The file is the one SubRosa wrote: unlocking it again sends nothing */
      await deviceA.read(vaultUseCaseProvider).lock();
      await deviceA.read(vaultUseCaseProvider).unlock(masterPassword);
      expect(await sync(deviceA).synchronize(), SyncOutcome.upToDate);
    });

    test('is sent too when the vault was set aside meanwhile', () async {
      await createVaultOnA();
      await sync(deviceA).synchronize();
      final file = deviceA.read(vaultSessionProvider).file!;

      await addAccountOutsideApp(deviceA, 'Added in KeePassXC');
      await openOn(deviceA, await copyAnotherVaultTo(deviceA, file));
      await openOn(deviceA, file);
      await sync(deviceA).synchronize();

      await useVaultOfServerOnB();
      expect(titlesOn(deviceB), ['Added in KeePassXC']);
    });

    test('an older copy never erases the accounts of the server', () async {
      final root = await createVaultOnA();
      final path = deviceA.read(vaultSessionProvider).file!.path;
      final olderCopy = filesOf(deviceA).files[path]!;
      await entries(deviceA).createEntry(draft(root, title: 'Recent'));
      await sync(deviceA).synchronize();

      await deviceA.read(vaultUseCaseProvider).lock();
      filesOf(deviceA).files[path] = olderCopy;
      await deviceA.read(vaultUseCaseProvider).unlock(masterPassword);
      await sync(deviceA).synchronize();

      expect(titlesOn(deviceA), ['Recent']);
      await useVaultOfServerOnB();
      expect(titlesOn(deviceB), ['Recent']);
    });

    test('does not prevent from adopting the password of the server', () async {
      const newPassword = 'another long password on B';
      await createVaultOnA();
      await sync(deviceA).synchronize();
      await useVaultOfServerOnB();
      await deviceB
          .read(vaultUseCaseProvider)
          .changeMasterPassword(
            currentPassword: masterPassword,
            newPassword: newPassword,
          );
      await sync(deviceB).synchronize();

      await addAccountOutsideApp(deviceA, 'Added in KeePassXC');
      await sync(
        deviceA,
      ).synchronize(remotePassword: newPassword, keepRemotePassword: true);

      expect(deviceA.read(syncStateProvider).status, SyncStatus.idle);
      await deviceA.read(vaultUseCaseProvider).lock();
      await deviceA.read(vaultUseCaseProvider).unlock(newPassword);
      expect(titlesOn(deviceA), ['Added in KeePassXC']);
    });
  });

  group('Envelope', () {
    final kdbxMagic = Uint8List.fromList([
      0x03,
      0xD9,
      0xA2,
      0x9A,
      0x67,
      0xFB,
      0x4B,
      0xB5,
    ]);
    VaultEnvelopeService envelope(ProviderContainer device) =>
        device.read(vaultEnvelopeServiceProvider);

    /// Opens the envelope stored by the server with [password], like a thief who knows it would.
    Future<Uint8List> openStored(String password) async {
      final stored = server.vaults.values.single.bytes;
      final service = envelope(deviceA);
      final key = await service.deriveKey(
        KdbxService.buildCredentials(password),
        salt: service.saltOf(stored),
      );

      return service.open(stored, key).vaultBytes;
    }

    test(
      'sends the server an envelope it cannot read, never the KeePass file',
      () async {
        final root = await createVaultOnA();
        await at(
          const Duration(hours: 1),
          () => entries(deviceA).createEntry(draft(root)),
        );
        await sync(deviceA).synchronize();

        final stored = server.vaults.values.single.bytes;
        expect(envelope(deviceA).isEnvelope(stored), isTrue);
        expect(stored.sublist(0, 8), isNot(kdbxMagic));
        expect(
          stored.length % Constantes.envelopePaddingBlockBytes,
          VaultEnvelopeService.headerLength + Constantes.envelopeTagLength,
          reason:
              'the server only learns the size to the nearest padding block',
        );

        /* The file on the disk is a plain KeePass file, the one inside the envelope */
        final files =
            deviceA.read(vaultFileRepositoryProvider)
                as FakeVaultFileRepository;
        final file = deviceA.read(vaultSessionProvider).file!;
        final onDisk = await files.readBytes(file);
        expect(onDisk.sublist(0, 8), kdbxMagic);
        expect(await openStored(masterPassword), onDisk);
        await expectLater(
          openStored('wrong password'),
          throwsA(isA<VaultEnvelopeKeyException>()),
        );
      },
    );

    test(
      'keeps the same salt across sessions and devices, and derives the key once per session',
      () async {
        final root = await createVaultOnA();
        await at(
          const Duration(hours: 1),
          () => entries(deviceA).createEntry(draft(root)),
        );
        await sync(deviceA).synchronize();
        final firstSalt = envelope(
          deviceA,
        ).saltOf(server.vaults.values.single.bytes);
        final keyOfA = deviceA
            .read(vaultSessionProvider.notifier)
            .openVault
            .envelopeKey;
        expect(keyOfA, isNotNull);

        await at(
          const Duration(hours: 2),
          () => entries(deviceA).createEntry(draft(root, title: 'Second')),
        );
        await sync(deviceA).synchronize();
        expect(
          identical(
            deviceA.read(vaultSessionProvider.notifier).openVault.envelopeKey,
            keyOfA,
          ),
          isTrue,
        );
        expect(
          envelope(deviceA).saltOf(server.vaults.values.single.bytes),
          firstSalt,
        );

        /* Device B adopts the vault and seals with the salt it found in the envelope */
        await sync(deviceB).adoptRemoteVault(
          (await sync(deviceB).listRemoteVaults()).single,
          masterPassword,
        );
        await at(
          const Duration(hours: 3),
          () => entries(deviceB).createEntry(draft(root, title: 'From B')),
        );
        await sync(deviceB).synchronize();
        expect(
          envelope(deviceB).saltOf(server.vaults.values.single.bytes),
          firstSalt,
        );
        final metadataOfB = await deviceB
            .read(syncRepositoryProvider)
            .getMetadata();
        expect(metadataOfB.envelopeSaltBytes, firstSalt);

        /* A locks and unlocks: the key is wiped, then derived again with the remembered salt */
        final vaultOfA = deviceA.read(vaultUseCaseProvider);
        await vaultOfA.lock();
        expect(
          keyOfA!.key.every((byte) => byte == 0),
          isTrue,
          reason: 'wiped with the vault',
        );
        await vaultOfA.unlock(masterPassword);
        expect(
          deviceA.read(vaultSessionProvider.notifier).openVault.envelopeKey,
          isNull,
        );
        expect(await sync(deviceA).synchronize(), SyncOutcome.downloaded);
        expect(
          envelope(deviceA).saltOf(server.vaults.values.single.bytes),
          firstSalt,
        );
        expect(
          entries(deviceA).getAllEntries().map((entry) => entry.title),
          contains('From B'),
        );
      },
    );

    test(
      'a new master password seals with a new key, which the other device must adopt',
      () async {
        final root = await createVaultOnA();
        await at(
          const Duration(hours: 1),
          () => entries(deviceA).createEntry(draft(root)),
        );
        await sync(deviceA).synchronize();
        await sync(deviceB).adoptRemoteVault(
          (await sync(deviceB).listRemoteVaults()).single,
          masterPassword,
        );

        const newPassword = 'new password on A';
        await at(const Duration(hours: 2), () {
          return deviceA
              .read(vaultUseCaseProvider)
              .changeMasterPassword(
                currentPassword: masterPassword,
                newPassword: newPassword,
              );
        });
        expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);
        await expectLater(
          openStored(masterPassword),
          throwsA(isA<VaultEnvelopeKeyException>()),
        );
        expect((await openStored(newPassword)).sublist(0, 8), kdbxMagic);

        /* B cannot open the envelope with its password: the usual password flow takes over */
        await expectLater(
          sync(deviceB).synchronize(),
          throwsA(isA<SyncRemotePasswordException>()),
        );
        expect(
          deviceB.read(syncStateProvider).status,
          SyncStatus.needsRemotePassword,
        );
        expect(
          await sync(
            deviceB,
          ).synchronize(remotePassword: newPassword, keepRemotePassword: true),
          SyncOutcome.downloaded,
        );
        final keyOfB = deviceB
            .read(vaultSessionProvider.notifier)
            .openVault
            .envelopeKey!;
        expect(
          keyOfB.matches(KdbxService.buildCredentials(newPassword)),
          isTrue,
        );
        expect((await openStored(newPassword)).sublist(0, 8), kdbxMagic);
      },
    );

    test(
      'refuses to adopt a remote vault with a wrong password without reading the file',
      () async {
        final root = await createVaultOnA();
        await at(
          const Duration(hours: 1),
          () => entries(deviceA).createEntry(draft(root)),
        );
        await sync(deviceA).synchronize();
        final remote = (await sync(deviceB).listRemoteVaults()).single;

        await expectLater(
          sync(deviceB).adoptRemoteVault(remote, 'wrong password'),
          throwsA(isA<InvalidMasterPasswordException>()),
        );
        expect(
          deviceB.read(vaultSessionProvider).status,
          isNot(VaultStatus.unlocked),
        );

        await sync(deviceB).adoptRemoteVault(remote, masterPassword);
        expect(deviceB.read(vaultSessionProvider).status, VaultStatus.unlocked);
      },
    );
  });

  group('Audit of 2026-11-20', () {
    test('never sends another vault over the linked remote one', () async {
      final root = await createVaultOnA();
      await at(
        const Duration(hours: 1),
        () => entries(deviceA).createEntry(draft(root)),
      );
      expect(await sync(deviceA).synchronize(), SyncOutcome.created);
      final versionBefore = server.vaults.values.single.version;

      /* The file of A is replaced by another vault with the same password, at the same path */
      await deviceB
          .read(vaultUseCaseProvider)
          .createVault(masterPassword: masterPassword, security: fastSecurity);
      final filesOfB =
          deviceB.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;
      final otherVaultBytes = await filesOfB.readBytes(
        deviceB.read(vaultSessionProvider).file!,
      );
      final filesOfA =
          deviceA.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;
      await deviceA.read(vaultUseCaseProvider).lock();
      filesOfA.files[deviceA.read(vaultSessionProvider).file!.path] =
          otherVaultBytes;
      await deviceA.read(vaultUseCaseProvider).unlock(masterPassword);
      await at(const Duration(hours: 2), () {
        return entries(
          deviceA,
        ).createEntry(draft(entries(deviceA).getGroupContent(null).group.uuid));
      });

      expect(await sync(deviceA).synchronize(), SyncOutcome.skipped);
      expect(server.vaults.values.single.version, versionBefore);
      expect(
        deviceA.read(syncStateProvider).errorMessage,
        contains('même coffre'),
      );
    });

    test(
      'adopts the salt of a downloaded envelope only once it opened with it',
      () async {
        final root = await createVaultOnA();
        await at(
          const Duration(hours: 1),
          () => entries(deviceA).createEntry(draft(root)),
        );
        await sync(deviceA).synchronize();
        final stored = server.vaults.values.single;
        final service = deviceA.read(vaultEnvelopeServiceProvider);
        final saltOfA = service.saltOf(stored.bytes);

        /* A malicious server puts its own salt in the envelope (the salt is authenticated:
         the envelope no longer opens) */
        final imposedSalt = Uint8List.fromList(
          List.filled(Constantes.envelopeSaltLength, 42),
        );
        final tampered = Uint8List.fromList(stored.bytes)
          ..setRange(5, 5 + imposedSalt.length, imposedSalt);
        stored.bytes = tampered;
        stored.version++;

        await expectLater(
          sync(deviceA).synchronize(),
          throwsA(isA<SyncRemotePasswordException>()),
        );

        final keyOfA = deviceA
            .read(vaultSessionProvider.notifier)
            .openVault
            .envelopeKey!;
        expect(
          keyOfA.hasSalt(saltOfA),
          isTrue,
          reason: 'the salt of the server was not adopted',
        );
      },
    );

    test(
      'a change saved just before the vault is locked is never taken for sent',
      () async {
        final root = await createVaultOnA();
        final site = await at(
          const Duration(hours: 1),
          () => entries(deviceA).createEntry(draft(root)),
        );
        await sync(deviceA).synchronize();
        await at(const Duration(hours: 2), () {
          return entries(
            deviceA,
          ).updateEntry(site.uuid, draft(root, password: 'first change'));
        });

        /* The upload is held on the network: a second change is saved, then the vault locks */
        server.uploadGate = Completer<void>();
        final upload = sync(deviceA).synchronize();
        await pumpEventQueue();
        await at(const Duration(hours: 3), () {
          return entries(
            deviceA,
          ).createEntry(draft(root, title: 'Saved before the lock'));
        });
        await deviceA.read(vaultUseCaseProvider).lock();
        server.uploadGate!.complete();
        expect(await upload, SyncOutcome.uploaded);

        final metadata = await deviceA
            .read(syncRepositoryProvider)
            .getMetadata();
        expect(
          metadata.hasLocalChanges,
          isTrue,
          reason: 'the second change is not on the server',
        );
        expect(metadata.envelopeSalt, isNotNull);
        server.uploadGate = null;
      },
    );

    test(
      'creates the remote vault under the readable name of the file',
      () async {
        await createVaultOnA();
        final fileName = deviceA.read(vaultSessionProvider).file!.name;

        expect(await sync(deviceA).synchronize(), SyncOutcome.created);

        expect(server.vaults.values.single.name, fileName);
      },
    );

    test(
      'creates the remote vault under another name when the name is taken',
      () async {
        await createVaultOnA();
        final fileName = deviceA.read(vaultSessionProvider).file!.name;
        server.vaults['vault-taken'] = StoredVault(
          id: 'vault-taken',
          name: fileName,
          bytes: Uint8List(1),
          version: 1,
        );

        /* The account already keeps a vault: this one is only sent once the user chose to */
        expect(
          await sync(deviceA).synchronize(createRemoteVault: true),
          SyncOutcome.created,
        );

        final created = server.vaults.values.singleWhere(
          (vault) => vault.id != 'vault-taken',
        );
        expect(
          created.name,
          '${path.basenameWithoutExtension(fileName)} (2).kdbx',
        );
      },
    );

    test('tries again later when the server is busy', () async {
      await createVaultOnA();
      server.busyRetryAfter = const Duration(seconds: 7);

      expect(await sync(deviceA).synchronize(), SyncOutcome.skipped);

      final state = deviceA.read(syncStateProvider);
      expect(state.status, SyncStatus.serverBusy);
      expect(state.status.waitsForUser, isFalse);
      expect(state.errorMessage, contains('7 s'));
      expect(server.vaults, isEmpty);
    });
  });

  group('Links of the vaults of this device', () {
    test(
      'opening a vault again keeps synchronising it with its remote vault, never with a copy',
      () async {
        final root = await createVaultOnA();
        await at(
          const Duration(hours: 1),
          () => entries(deviceA).createEntry(draft(root)),
        );
        expect(await sync(deviceA).synchronize(), SyncOutcome.created);
        final fileOfA = deviceA.read(vaultSessionProvider).file!;

        /* Another vault is opened on the device: the account keeps a vault, the user chooses */
        await openOn(deviceA, await copyAnotherVaultTo(deviceA, fileOfA));
        expect(await sync(deviceA).synchronize(), SyncOutcome.skipped);
        expect(
          deviceA.read(syncStateProvider).status,
          SyncStatus.needsVaultChoice,
        );
        expect(server.vaults, hasLength(1));

        /* The first vault is opened again and changed: the change reaches its own remote vault */
        await openOn(deviceA, fileOfA);
        await at(const Duration(hours: 2), () {
          final rootAgain = entries(deviceA).getGroupContent(null).group.uuid;
          return entries(
            deviceA,
          ).createEntry(draft(rootAgain, title: 'After reopening'));
        });
        expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);

        expect(server.vaults, hasLength(1));
        expect(server.vaults.values.single.version, 2);
        expect(deviceA.read(syncStateProvider).status, SyncStatus.idle);
      },
    );

    test(
      'sends a vault linked to none as a new vault of the account, once the user chose it',
      () async {
        await createVaultOnA();
        expect(await sync(deviceA).synchronize(), SyncOutcome.created);
        await openOn(
          deviceA,
          await copyAnotherVaultTo(
            deviceA,
            deviceA.read(vaultSessionProvider).file!,
          ),
        );

        expect(
          await sync(deviceA).synchronize(createRemoteVault: true),
          SyncOutcome.created,
        );

        expect(server.vaults, hasLength(2));
        expect(deviceA.read(syncStateProvider).status, SyncStatus.idle);
      },
    );

    test(
      'an answer of the user waits for the synchronisation running, instead of being dropped',
      () async {
        final root = await createVaultOnA();
        expect(await sync(deviceA).synchronize(), SyncOutcome.created);
        await at(
          const Duration(hours: 1),
          () => entries(deviceA).createEntry(draft(root)),
        );

        /* The upload is held on the network while the user answers */
        server.uploadGate = Completer<void>();
        final running = sync(deviceA).synchronize();
        await pumpEventQueue();
        final answered = sync(deviceA).synchronize(createRemoteVault: true);
        server.uploadGate!.complete();
        server.uploadGate = null;

        expect(await running, SyncOutcome.uploaded);
        expect(
          await answered,
          SyncOutcome.upToDate,
          reason: 'the answer ran its own synchronisation',
        );
      },
    );

    test(
      'forgets the link set aside to a remote vault deleted from the account screen',
      () async {
        await createVaultOnA();
        await sync(deviceA).synchronize();
        final remoteVaultId = server.vaults.keys.single;
        await openOn(
          deviceA,
          await copyAnotherVaultTo(
            deviceA,
            deviceA.read(vaultSessionProvider).file!,
          ),
        );

        expect(await sync(deviceA).deleteRemoteVault(remoteVaultId), isFalse);

        final repository =
            deviceA.read(syncRepositoryProvider) as FakeSyncRepository;
        expect(repository.archivedLinks, isEmpty);
      },
    );

    test(
      'deleting every vault of the account forgets every link of the device',
      () async {
        await createVaultOnA();
        await sync(deviceA).synchronize();
        await openOn(
          deviceA,
          await copyAnotherVaultTo(
            deviceA,
            deviceA.read(vaultSessionProvider).file!,
          ),
        );
        await sync(deviceA).synchronize(createRemoteVault: true);

        await sync(deviceA).deleteAllRemoteVaults();

        final repository =
            deviceA.read(syncRepositoryProvider) as FakeSyncRepository;
        expect(server.vaults, isEmpty);
        expect(repository.metadata.remoteVaultId, isNull);
        expect(repository.archivedLinks, isEmpty);
      },
    );
  });

  group('Version sealed in the envelope', () {
    /// Device A sends two versions, device B follows the vault: returns the envelope of
    /// the first version, which a malicious server could replay.
    Future<Uint8List> sendTwoVersionsFromA() async {
      final root = await createVaultOnA();
      expect(await sync(deviceA).synchronize(), SyncOutcome.created);
      final firstEnvelope = server.vaults.values.single.bytes;

      await sync(deviceB).adoptRemoteVault(
        (await sync(deviceB).listRemoteVaults()).single,
        masterPassword,
      );
      await at(
        const Duration(hours: 1),
        () => entries(deviceA).createEntry(draft(root)),
      );
      expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);

      return firstEnvelope;
    }

    test(
      'refuses an old envelope that the server announces as the latest version',
      () async {
        final firstEnvelope = await sendTwoVersionsFromA();
        final stored = server.vaults.values.single;
        stored.bytes = firstEnvelope;
        stored.version = 3;

        expect(await sync(deviceB).synchronize(), SyncOutcome.skipped);

        final state = deviceB.read(syncStateProvider);
        final repository =
            deviceB.read(syncRepositoryProvider) as FakeSyncRepository;
        expect(state.status, SyncStatus.error);
        expect(state.errorMessage, contains('version 1'));
        expect(
          repository.metadata.lastVersion,
          1,
          reason: 'the replayed version was not adopted',
        );
        expect(entries(deviceB).getAllEntries(), isEmpty);
      },
    );

    test(
      'refuses to get on a new device an old envelope announced as the latest version',
      () async {
        final firstEnvelope = await sendTwoVersionsFromA();
        final stored = server.vaults.values.single;
        stored.bytes = firstEnvelope;
        final newDevice = createTestContainer(server: server);
        await logInAndEnableSync(newDevice);

        await expectLater(
          sync(newDevice).adoptRemoteVault(stored.toRemote(), masterPassword),
          throwsA(isA<SyncReplayedVersionException>()),
        );

        expect(
          newDevice.read(vaultSessionProvider).status,
          isNot(VaultStatus.unlocked),
        );
      },
    );

    test(
      'starts again when another device sent a version during the download',
      () async {
        await sendTwoVersionsFromA();
        final root = entries(deviceA).getGroupContent(null).group.uuid;

        /* Device B asked the version, and its download is still on the network */
        server.downloadGate = Completer<void>();
        final synchronisationOfB = sync(deviceB).synchronize();
        await pumpEventQueue();

        /* Device A sends one more version meanwhile: B receives a newer one than announced */
        await at(const Duration(hours: 2), () {
          return entries(
            deviceA,
          ).createEntry(draft(root, title: 'Sent meanwhile'));
        });
        expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);
        final gate = server.downloadGate!;
        server.downloadGate = null;
        gate.complete();

        expect(await synchronisationOfB, SyncOutcome.downloaded);
        expect(
          entries(deviceB).getAllEntries().map((entry) => entry.title),
          contains('Sent meanwhile'),
        );
        expect(
          (deviceB.read(syncRepositoryProvider) as FakeSyncRepository)
              .metadata
              .lastVersion,
          3,
        );
      },
    );

    test(
      'refuses an envelope of a format this version does not read',
      () async {
        await sendTwoVersionsFromA();
        final stored = server.vaults.values.single;
        stored.bytes = Uint8List.fromList(stored.bytes)..[4] = 1;
        stored.version++;

        expect(await sync(deviceB).synchronize(), SyncOutcome.skipped);

        expect(
          deviceB.read(syncStateProvider).errorMessage,
          contains('autre version de SubRosa'),
        );
      },
    );
  });

  group('A server restored from a backup', () {
    List<String> titlesOf(ProviderContainer device) {
      final allEntries = entries(device).getAllEntries();
      return allEntries.map((entry) => entry.title).toList();
    }

    /// A and B share the vault at version 1. A sends version 2, which the restoration
    /// of a backup taken before erases, then B sends its own version 2: other bytes
    /// under the version A synchronised last. Returns the uuid of the root folder.
    Future<String> restoreServerThenLetBSendTheSameVersion() async {
      final root = await createVaultOnA();
      expect(await sync(deviceA).synchronize(), SyncOutcome.created);
      await sync(deviceB).adoptRemoteVault(
        (await sync(deviceB).listRemoteVaults()).single,
        masterPassword,
      );
      final backup = server.backUp();

      await at(const Duration(hours: 1), () {
        return entries(
          deviceA,
        ).createEntry(draft(root, title: 'Lost by the server'));
      });
      expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);
      server.restore(backup);

      await at(
        const Duration(hours: 2),
        () => entries(deviceB).createEntry(draft(root, title: 'From B')),
      );
      expect(await sync(deviceB).synchronize(), SyncOutcome.uploaded);
      expect(server.vaults.values.single.version, 2);

      return root;
    }

    test(
      'a device merges the bytes another device sent under its last version, instead of overwriting them',
      () async {
        final root = await restoreServerThenLetBSendTheSameVersion();

        await at(const Duration(hours: 3), () {
          return entries(
            deviceA,
          ).createEntry(draft(root, title: 'Second from A'));
        });
        expect(await sync(deviceA).synchronize(), SyncOutcome.merged);

        expect(server.vaults.values.single.version, 3);
        expect(
          titlesOf(deviceA),
          containsAll(['Lost by the server', 'From B', 'Second from A']),
        );
        expect(await sync(deviceB).synchronize(), SyncOutcome.downloaded);
        expect(
          titlesOf(deviceB),
          containsAll(['Lost by the server', 'From B', 'Second from A']),
          reason: 'the server holds the changes of both devices',
        );
      },
    );

    test(
      'a device sends back the version the server lost, even without any new change',
      () async {
        await restoreServerThenLetBSendTheSameVersion();

        expect(await sync(deviceA).synchronize(), SyncOutcome.merged);

        expect(server.vaults.values.single.version, 3);
        expect(await sync(deviceB).synchronize(), SyncOutcome.downloaded);
        expect(titlesOf(deviceB), contains('Lost by the server'));
      },
    );
  });

  group('Getting a vault of the server on a device that already has it', () {
    /// Opens on device B a copy of the file of device A, got outside of the application
    /// (USB key, cloud folder): the same vault, linked to nothing on B.
    Future<void> openCopyOfTheVaultOfAOnB() async {
      final fileOfA = deviceA.read(vaultSessionProvider).file!;
      final filesOfA =
          deviceA.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;
      final filesOfB =
          deviceB.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;
      filesOfB.files[fileOfA.path] = Uint8List.fromList(
        filesOfA.files[fileOfA.path]!,
      );

      await openOn(deviceB, fileOfA);
    }

    test(
      'merges the vault of the server into the open one instead of replacing it',
      () async {
        final root = await createVaultOnA();
        await at(
          const Duration(hours: 1),
          () => entries(
            deviceA,
          ).createEntry(draft(root, title: 'Before the copy')),
        );
        await openCopyOfTheVaultOfAOnB();
        expect(await sync(deviceA).synchronize(), SyncOutcome.created);

        /* Both devices change their copy, then B gets the vault of the server */
        await at(
          const Duration(hours: 2),
          () => entries(deviceA).createEntry(draft(root, title: 'Added on A')),
        );
        expect(await sync(deviceA).synchronize(), SyncOutcome.uploaded);
        await at(
          const Duration(hours: 3),
          () => entries(deviceB).createEntry(draft(root, title: 'Added on B')),
        );
        final fileOfB = deviceB.read(vaultSessionProvider).file!;

        final adoption = await sync(deviceB).adoptRemoteVault(
          (await sync(deviceB).listRemoteVaults()).single,
          masterPassword,
        );
        expect(adoption, RemoteVaultAdoption.linkedToOpenVault);
        expect(await sync(deviceB).synchronize(), SyncOutcome.merged);

        expect(
          deviceB.read(vaultSessionProvider).file,
          fileOfB,
          reason: 'the file of the device is kept',
        );
        expect(
          entries(deviceB).getAllEntries().map((entry) => entry.title),
          containsAll(['Before the copy', 'Added on A', 'Added on B']),
        );
        expect(server.vaults, hasLength(1));
        expect(server.vaults.values.single.version, 3);
      },
    );

    test(
      'warns before replacing a locked vault whose changes were never sent',
      () async {
        final root = await createVaultOnA();
        expect(await sync(deviceA).synchronize(), SyncOutcome.created);
        final remote = (await sync(deviceB).listRemoteVaults()).single;
        await sync(deviceB).adoptRemoteVault(remote, masterPassword);
        expect(
          await sync(deviceB).adoptionWouldAbandonChanges(remote.id),
          isFalse,
        );

        await at(
          const Duration(hours: 1),
          () => entries(deviceB).createEntry(draft(root)),
        );
        sync(deviceB).cancelScheduledSynchronisation();
        expect(
          await sync(deviceB).adoptionWouldAbandonChanges(remote.id),
          isFalse,
          reason: 'an open vault synchronises: nothing is left behind',
        );

        await deviceB.read(vaultUseCaseProvider).lock();
        expect(
          await sync(deviceB).adoptionWouldAbandonChanges(remote.id),
          isTrue,
        );
      },
    );
  });

  test('skips the synchronisation when it is disabled', () async {
    final offlineDevice = createTestContainer(server: server);
    await offlineDevice
        .read(vaultUseCaseProvider)
        .createVault(masterPassword: masterPassword, security: fastSecurity);

    expect(await sync(offlineDevice).synchronize(), SyncOutcome.skipped);
    expect(server.vaults, isEmpty);
    expect(offlineDevice.read(syncStateProvider).status, SyncStatus.disabled);
  });
}
