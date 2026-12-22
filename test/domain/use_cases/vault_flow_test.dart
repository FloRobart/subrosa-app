import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/data/services/security/biometric_key_store.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_security_settings.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

import '../../helpers/fake_services.dart';
import '../../helpers/fake_vault_file_repository.dart';
import '../../helpers/test_container.dart';

void main() {
  late ProviderContainer container;
  const masterPassword = 'correct horse battery staple';

  setUp(() {
    container = createTestContainer();
  });

  VaultUseCase vaultUseCase() => container.read(vaultUseCaseProvider);
  EntryUseCase entryUseCase() => container.read(entryUseCaseProvider);
  GroupUseCase groupUseCase() => container.read(groupUseCaseProvider);
  VaultStatus status() => container.read(vaultSessionProvider).status;

  Future<void> createVault() async {
    await vaultUseCase().createVault(
      masterPassword: masterPassword,
      security: fastSecurity,
    );
  }

  EntryDraft draft(String groupUuid) {
    return EntryDraft(
      title: 'Gmail',
      username: 'me@gmail.com',
      password: 'first password',
      url: 'https://mail.google.com',
      notes: '',
      groupUuid: groupUuid,
    );
  }

  group('Vault lifecycle', () {
    test('creates a vault, adds, edits and deletes an account', () async {
      await createVault();
      expect(status(), VaultStatus.unlocked);

      final root = entryUseCase().getGroupContent(null).group;
      final created = await entryUseCase().createEntry(draft(root.uuid));
      expect(
        entryUseCase()
            .getGroupContent(null)
            .entries
            .map((entry) => entry.title),
        ['Gmail'],
      );

      await entryUseCase().updateEntry(
        created.uuid,
        draft(root.uuid).copyWith(
          password: 'second password',
          customFields: const [
            EntryField(name: 'PIN', value: '1234', isProtected: true),
          ],
        ),
      );
      final details = entryUseCase().getEntryDetails(created.uuid)!;
      expect(details.password, 'second password');
      expect(details.customFields.single.name, 'PIN');

      /* First deletion: the account goes to the recycle bin */
      await entryUseCase().deleteEntry(created.uuid);
      final content = entryUseCase().getGroupContent(null);
      expect(content.entries, isEmpty);
      final recycleBin = content.groups.singleWhere(
        (group) => group.isRecycleBin,
      );
      expect(recycleBin.name, 'Corbeille');
      expect(recycleBin.entryCount, 1);

      /* Second deletion: the account is gone for good */
      await entryUseCase().deleteEntry(created.uuid);
      expect(entryUseCase().getGroupContent(recycleBin.uuid).entries, isEmpty);
      expect(entryUseCase().getEntryDetails(created.uuid), isNull);
    });

    test(
      'locks, reopens with the master password and refuses a wrong one',
      () async {
        await createVault();
        final root = entryUseCase().getGroupContent(null).group;
        await entryUseCase().createEntry(draft(root.uuid));

        await vaultUseCase().lock();
        expect(status(), VaultStatus.locked);
        expect(
          container.read(vaultSessionProvider.notifier).isUnlocked,
          isFalse,
        );

        await expectLater(
          vaultUseCase().unlock('wrong password'),
          throwsA(isA<InvalidMasterPasswordException>()),
        );
        expect(status(), VaultStatus.locked);

        await vaultUseCase().unlock(masterPassword);
        expect(status(), VaultStatus.unlocked);
        expect(entryUseCase().getAllEntries().single.title, 'Gmail');
      },
    );

    test('changes the master password', () async {
      await createVault();

      await expectLater(
        vaultUseCase().changeMasterPassword(
          currentPassword: 'wrong',
          newPassword: 'new password',
        ),
        throwsA(isA<InvalidMasterPasswordException>()),
      );
      await vaultUseCase().changeMasterPassword(
        currentPassword: masterPassword,
        newPassword: 'new password',
      );

      await vaultUseCase().lock();
      await expectLater(
        vaultUseCase().unlock(masterPassword),
        throwsA(isA<InvalidMasterPasswordException>()),
      );
      await vaultUseCase().unlock('new password');
      expect(status(), VaultStatus.unlocked);
    });

    test('enables the biometric unlock and reopens with it', () async {
      await createVault();
      expect(await vaultUseCase().canUnlockWithBiometrics(), isFalse);

      await vaultUseCase().enableBiometricUnlock(
        masterPassword: masterPassword,
      );
      await vaultUseCase().lock();
      expect(await vaultUseCase().canUnlockWithBiometrics(), isTrue);

      await vaultUseCase().unlockWithBiometrics();
      expect(status(), VaultStatus.unlocked);

      await expectLater(
        vaultUseCase().disableBiometricUnlock(masterPassword: 'wrong'),
        throwsA(isA<InvalidMasterPasswordException>()),
      );
      expect(await vaultUseCase().canUnlockWithBiometrics(), isTrue);

      await vaultUseCase().disableBiometricUnlock(
        masterPassword: masterPassword,
      );
      expect(await vaultUseCase().canUnlockWithBiometrics(), isFalse);
    });

    test(
      'disables the biometric unlock when its key became unusable',
      () async {
        await createVault();
        await vaultUseCase().enableBiometricUnlock(
          masterPassword: masterPassword,
        );
        await vaultUseCase().lock();
        final keyStore =
            container.read(biometricKeyStoreProvider) as FakeBiometricKeyStore;
        keyStore.invalidated = true;

        await expectLater(
          vaultUseCase().unlockWithBiometrics(),
          throwsA(isA<BiometricKeyInvalidatedException>()),
        );

        expect(status(), VaultStatus.locked);
        expect(await vaultUseCase().canUnlockWithBiometrics(), isFalse);
        expect(keyStore.storedKey, isNull);
      },
    );

    test(
      'refreshes the biometric key when the master password changes',
      () async {
        await createVault();
        await vaultUseCase().enableBiometricUnlock(
          masterPassword: masterPassword,
        );

        await vaultUseCase().changeMasterPassword(
          currentPassword: masterPassword,
          newPassword: 'new password',
        );
        await vaultUseCase().lock();
        await vaultUseCase().unlockWithBiometrics();

        expect(status(), VaultStatus.unlocked);
      },
    );

    test(
      'keeps no backup encrypted with the previous master password or settings',
      () async {
        await createVault();
        final files =
            container.read(vaultFileRepositoryProvider)
                as FakeVaultFileRepository;
        final file = container.read(vaultSessionProvider).file!;
        final root = entryUseCase().getGroupContent(null).group;

        /* An ordinary save keeps the previous version as a backup */
        await entryUseCase().createEntry(draft(root.uuid));
        expect(files.files, contains(files.backupPathOf(file)));

        await vaultUseCase().changeMasterPassword(
          currentPassword: masterPassword,
          newPassword: 'new password',
        );
        expect(files.files, isNot(contains(files.backupPathOf(file))));

        await entryUseCase().createEntry(
          draft(root.uuid).copyWith(title: 'Other'),
        );
        expect(files.files, contains(files.backupPathOf(file)));

        await vaultUseCase().updateSecuritySettings(
          fastSecurity.copyWith(iterations: 2),
          masterPassword: 'new password',
        );
        expect(files.files, isNot(contains(files.backupPathOf(file))));
      },
    );

    test(
      'asks the master password again before an export or weaker settings',
      () async {
        await createVault();

        await expectLater(
          vaultUseCase().exportVault(masterPassword: 'wrong'),
          throwsA(isA<InvalidMasterPasswordException>()),
        );
        expect(
          await vaultUseCase().exportVault(masterPassword: masterPassword),
          isTrue,
        );

        await expectLater(
          vaultUseCase().updateSecuritySettings(
            fastSecurity,
            masterPassword: 'wrong',
          ),
          throwsA(isA<InvalidMasterPasswordException>()),
        );
        expect(vaultUseCase().getSecuritySettings(), fastSecurity);
      },
    );

    test('a damaged file is reported as unreadable, not as a crash', () async {
      await createVault();
      final files =
          container.read(vaultFileRepositoryProvider)
              as FakeVaultFileRepository;
      final file = container.read(vaultSessionProvider).file!;
      await vaultUseCase().lock();

      files.files[file.path] = Uint8List.fromList(List.filled(300, 7));
      files.files.remove(files.backupPathOf(file));

      await expectLater(
        vaultUseCase().unlock(masterPassword),
        throwsA(isA<VaultOpenException>()),
      );
      expect(status(), VaultStatus.locked);
    });

    test('creates, renames and deletes folders', () async {
      await createVault();

      final group = await groupUseCase().createGroup(
        parentUuid: null,
        name: 'Perso',
      );
      expect(
        groupUseCase().getGroupPaths().map((path) => path.path),
        contains('SubRosa / Perso'),
      );

      await groupUseCase().renameGroup(group.uuid, 'Famille');
      expect(
        groupUseCase().getGroupPaths().map((path) => path.path),
        contains('SubRosa / Famille'),
      );

      await groupUseCase().deleteGroup(group.uuid);
      expect(
        groupUseCase().getGroupPaths().map((path) => path.path),
        isNot(contains('SubRosa / Famille')),
      );
      expect(
        entryUseCase().getGroupContent(null).groups.single.isRecycleBin,
        isTrue,
      );
    });

    test('searches the accounts by title, user name or site', () async {
      await createVault();
      final root = entryUseCase().getGroupContent(null).group;
      await entryUseCase().createEntry(draft(root.uuid));
      await entryUseCase().createEntry(
        draft(
          root.uuid,
        ).copyWith(title: 'Banque', username: 'john', url: 'https://bank.fr'),
      );

      expect(entryUseCase().searchEntries('gma').single.title, 'Gmail');
      expect(entryUseCase().searchEntries('JOHN').single.title, 'Banque');
      expect(entryUseCase().searchEntries('bank.fr').single.title, 'Banque');
      expect(entryUseCase().searchEntries('nothing'), isEmpty);
      expect(entryUseCase().searchEntries('  '), isEmpty);
    });

    test('applies new security settings to the file', () async {
      await createVault();
      const aesSettings = VaultSecuritySettings(
        keyDerivation: KeyDerivationKind.aesKdf,
        aesKdfRounds: 10000,
        cipher: VaultCipher.chaCha20,
      );

      await vaultUseCase().updateSecuritySettings(
        aesSettings,
        masterPassword: masterPassword,
      );
      await vaultUseCase().lock();
      await vaultUseCase().unlock(masterPassword);

      expect(vaultUseCase().getSecuritySettings(), aesSettings);
    });

    test('forgets the vault to start again', () async {
      await createVault();

      await vaultUseCase().deleteVault(masterPassword: masterPassword);

      expect(status(), VaultStatus.missing);
      expect(container.read(vaultSessionProvider).file, isNull);
    });
  });

  group('Folder holding the recycle bin', () {
    test(
      'goes to the recycle bin with its accounts, instead of vanishing with it',
      () async {
        await createVault();
        final root = entryUseCase().getGroupContent(null).group;
        final personal = await groupUseCase().createGroup(
          parentUuid: root.uuid,
          name: 'Perso',
        );
        final account = await entryUseCase().createEntry(draft(personal.uuid));

        /* Like a file coming from another KeePass application: the recycle bin is in the folder */
        final vault = container.read(vaultSessionProvider.notifier).openVault;
        final recycleBin = EntryUseCase.recycleBinOf(vault);
        vault.kdbxFile.move(
          recycleBin,
          vault.kdbxFile.findGroupByUuid(KdbxUuid(personal.uuid)),
        );

        await groupUseCase().deleteGroup(personal.uuid);
        expect(recycleBin.parent, vault.rootGroup);
        expect(
          groupUseCase().deletesForGood(personal.uuid),
          isTrue,
          reason: 'the folder is in the recycle bin',
        );

        /* The folder and its account are written in the file, not lost at the save */
        await vaultUseCase().lock();
        await vaultUseCase().unlock(masterPassword);
        final reopened = container
            .read(vaultSessionProvider.notifier)
            .openVault;
        expect(
          reopened.rootGroup.getAllEntries().map((entry) => entry.uuid.uuid),
          contains(account.uuid),
        );
      },
    );
  });

  group('Master password of the open vault', () {
    test(
      'is recognised, and nothing is told while the vault is locked',
      () async {
        await createVault();
        expect(vaultUseCase().isMasterPassword(masterPassword), isTrue);
        expect(vaultUseCase().isMasterPassword('another password'), isFalse);

        await vaultUseCase().lock();
        expect(vaultUseCase().isMasterPassword(masterPassword), isNull);
      },
    );
  });

  group('Actions that ask the master password again', () {
    FakeVaultFileRepository files() =>
        container.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;
    FakeBiometricKeyStore keyStore() =>
        container.read(biometricKeyStoreProvider) as FakeBiometricKeyStore;

    test(
      'the biometric unlock is not enabled with a wrong master password',
      () async {
        await createVault();

        await expectLater(
          vaultUseCase().enableBiometricUnlock(masterPassword: 'wrong'),
          throwsA(isA<InvalidMasterPasswordException>()),
        );

        expect(await vaultUseCase().canUnlockWithBiometrics(), isFalse);
        expect(keyStore().storedKey, isNull);
      },
    );

    test(
      'the file of the vault is not deleted with a wrong master password',
      () async {
        await createVault();
        final file = container.read(vaultSessionProvider).file!;

        await expectLater(
          vaultUseCase().deleteVault(masterPassword: 'wrong'),
          throwsA(isA<InvalidMasterPasswordException>()),
        );
        expect(status(), VaultStatus.unlocked);
        expect(files().files, contains(file.path));

        await vaultUseCase().deleteVault(masterPassword: masterPassword);
        expect(files().files, isNot(contains(file.path)));
      },
    );

    test(
      'using another file ends the biometric unlock, so the open vault asks its master password',
      () async {
        await createVault();
        await vaultUseCase().enableBiometricUnlock(
          masterPassword: masterPassword,
        );
        expect(
          await vaultUseCase().forgettingVaultEndsBiometricUnlock(),
          isTrue,
        );

        await expectLater(
          vaultUseCase().forgetVault(),
          throwsA(isA<InvalidMasterPasswordException>()),
        );
        expect(status(), VaultStatus.unlocked);
        expect(keyStore().storedKey, isNotNull);

        await vaultUseCase().forgetVault(masterPassword: masterPassword);
        expect(status(), VaultStatus.missing);
        expect(keyStore().storedKey, isNull);
      },
    );

    test(
      'from the lock screen, the biometric prompt confirms the end of the biometric unlock',
      () async {
        await createVault();
        await vaultUseCase().enableBiometricUnlock(
          masterPassword: masterPassword,
        );
        await vaultUseCase().lock();

        /* Someone else holds the phone: the prompt is not passed, nothing changes */
        keyStore().cancelsPrompt = true;
        await expectLater(
          vaultUseCase().forgetVault(),
          throwsA(isA<BiometricCancelledException>()),
        );
        expect(status(), VaultStatus.locked);
        expect(await vaultUseCase().canUnlockWithBiometrics(), isTrue);

        keyStore().cancelsPrompt = false;
        await vaultUseCase().forgetVault();
        expect(status(), VaultStatus.missing);
      },
    );

    test(
      'without biometric unlock, another file is used from the lock screen without any proof',
      () async {
        await createVault();
        final file = container.read(vaultSessionProvider).file!;
        await vaultUseCase().lock();

        /* A forgotten master password must not lock the user in this vault: nothing is lost */
        await vaultUseCase().forgetVault();

        expect(status(), VaultStatus.missing);
        expect(files().files, contains(file.path));
      },
    );

    test(
      'a master password change that could not be written keeps the current password',
      () async {
        await createVault();
        final root = entryUseCase().getGroupContent(null).group;

        files().writeFailure = Exception('disk full');
        await expectLater(
          vaultUseCase().changeMasterPassword(
            currentPassword: masterPassword,
            newPassword: 'new password',
          ),
          throwsException,
        );

        /* The next save writes the file with the password the user still knows */
        files().writeFailure = null;
        await entryUseCase().createEntry(draft(root.uuid));
        await vaultUseCase().lock();
        await expectLater(
          vaultUseCase().unlock('new password'),
          throwsA(isA<InvalidMasterPasswordException>()),
        );
        await vaultUseCase().unlock(masterPassword);
        expect(status(), VaultStatus.unlocked);
      },
    );
  });

  group('Audit of 2026-11-20', () {
    FakeVaultFileRepository files() =>
        container.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;

    /// Another writer (the autofill window, KeePassXC) adds an account to the file on the disk.
    Future<void> addAccountBehindTheSession(String title) async {
      final file = container.read(vaultSessionProvider).file!;
      final service = createTestKdbxService();
      final other = await service.open(
        files().files[file.path]!,
        KdbxService.buildCredentials(masterPassword),
      );
      final entry = KdbxEntry.create(other, other.body.rootGroup);
      other.body.rootGroup.addEntry(entry);
      entry.setString(KdbxKeyCommon.TITLE, PlainValue(title));
      files().files[file.path] = await service.save(other);
    }

    test(
      'locking during a save writes the real content before wiping it',
      () async {
        await createVault();
        final root = entryUseCase().getGroupContent(null).group;
        final created = await entryUseCase().createEntry(draft(root.uuid));

        final saving = entryUseCase().updateEntry(
          created.uuid,
          draft(root.uuid).copyWith(password: 'saved before the lock'),
        );
        await vaultUseCase().lock();
        await saving;

        await vaultUseCase().unlock(masterPassword);
        expect(
          entryUseCase().getEntryDetails(created.uuid)!.password,
          'saved before the lock',
        );
      },
    );

    test(
      'merges what another writer saved in the file instead of overwriting it',
      () async {
        await createVault();
        final root = entryUseCase().getGroupContent(null).group;
        await addAccountBehindTheSession('Saved by the autofill window');

        await entryUseCase().createEntry(draft(root.uuid));

        final titles = entryUseCase().getAllEntries().map(
          (entry) => entry.title,
        );
        expect(titles, containsAll(['Gmail', 'Saved by the autofill window']));
        await vaultUseCase().lock();
        await vaultUseCase().unlock(masterPassword);
        expect(
          entryUseCase().getAllEntries().map((entry) => entry.title),
          containsAll(['Gmail', 'Saved by the autofill window']),
        );
      },
    );

    test('never writes over a file that now holds another database', () async {
      await createVault();
      final file = container.read(vaultSessionProvider).file!;
      final root = entryUseCase().getGroupContent(null).group;

      /* Another vault, with the same master password, replaced the file */
      final service = createTestKdbxService();
      final otherVault = service.create(
        databaseName: 'Other',
        credentials: KdbxService.buildCredentials(masterPassword),
        security: fastSecurity,
      );
      final otherBytes = await service.save(otherVault);
      files().files[file.path] = otherBytes;

      await expectLater(
        entryUseCase().createEntry(draft(root.uuid)),
        throwsA(isA<VaultFileReplacedException>()),
      );
      expect(files().files[file.path], otherBytes);
    });

    test(
      'a vault of the private storage can be opened again after using another file',
      () async {
        await createVault();
        final file = container.read(vaultSessionProvider).file!;

        await vaultUseCase().forgetVault();
        expect(status(), VaultStatus.missing);

        final deviceVaults = await vaultUseCase().listDeviceVaults();
        expect(deviceVaults.map((vault) => vault.path), [file.path]);

        await vaultUseCase().reopenDeviceVault(deviceVaults.single);
        expect(status(), VaultStatus.locked);
        await vaultUseCase().unlock(masterPassword);
        expect(status(), VaultStatus.unlocked);
      },
    );

    test(
      'changes the master password of a file another writer changed meanwhile',
      () async {
        await createVault();
        await addAccountBehindTheSession('Saved by KeePassXC');

        await vaultUseCase().changeMasterPassword(
          currentPassword: masterPassword,
          newPassword: 'new password',
        );

        await vaultUseCase().lock();
        await expectLater(
          vaultUseCase().unlock(masterPassword),
          throwsA(isA<InvalidMasterPasswordException>()),
        );
        await vaultUseCase().unlock('new password');
        expect(
          entryUseCase().getAllEntries().single.title,
          'Saved by KeePassXC',
        );
      },
    );
  });

  group('A change that cannot be written is taken back', () {
    FakeVaultFileRepository files() =>
        container.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;

    /// Runs [action] while the disk is full, and expects it to fail.
    Future<void> expectFailsOnFullDisk(Future<void> Function() action) async {
      files().writeFailure = Exception('disk full');
      await expectLater(action(), throwsException);
      files().writeFailure = null;
    }

    Future<bool> hasLocalChanges() async {
      final metadata = await container
          .read(syncRepositoryProvider)
          .getMetadata();
      return metadata.hasLocalChanges;
    }

    test('trying to create an account again does not duplicate it', () async {
      await createVault();
      final root = entryUseCase().getGroupContent(null).group;

      await expectFailsOnFullDisk(
        () => entryUseCase().createEntry(draft(root.uuid)),
      );
      expect(entryUseCase().getAllEntries(), isEmpty);
      expect(await hasLocalChanges(), isFalse);

      await entryUseCase().createEntry(draft(root.uuid));
      expect(entryUseCase().getAllEntries(), hasLength(1));
      expect(await hasLocalChanges(), isTrue);
    });

    test('an account keeps its values and its folder', () async {
      await createVault();
      final root = entryUseCase().getGroupContent(null).group;
      final folder = await groupUseCase().createGroup(
        parentUuid: root.uuid,
        name: 'Folder',
      );
      final created = await entryUseCase().createEntry(draft(root.uuid));

      await expectFailsOnFullDisk(
        () => entryUseCase().updateEntry(
          created.uuid,
          draft(folder.uuid).copyWith(password: 'second password'),
        ),
      );

      final details = entryUseCase().getEntryDetails(created.uuid)!;
      expect(details.password, 'first password');
      expect(details.groupUuid, root.uuid);
      expect(entryUseCase().getGroupContent(folder.uuid).entries, isEmpty);
    });

    test('a deleted account stays, in its folder then in the bin', () async {
      await createVault();
      final root = entryUseCase().getGroupContent(null).group;
      final created = await entryUseCase().createEntry(draft(root.uuid));

      await expectFailsOnFullDisk(
        () => entryUseCase().deleteEntry(created.uuid),
      );
      final content = entryUseCase().getGroupContent(null);
      expect(content.entries.single.uuid, created.uuid);
      expect(content.groups, isEmpty);

      await entryUseCase().deleteEntry(created.uuid);
      final recycleBin = entryUseCase().getGroupContent(null).groups.single;
      await expectFailsOnFullDisk(
        () => entryUseCase().deleteEntry(created.uuid),
      );
      expect(
        entryUseCase().getGroupContent(recycleBin.uuid).entries.single.uuid,
        created.uuid,
      );
    });

    test('a folder keeps its name and its place', () async {
      await createVault();
      final root = entryUseCase().getGroupContent(null).group;

      await expectFailsOnFullDisk(
        () => groupUseCase().createGroup(parentUuid: root.uuid, name: 'Folder'),
      );
      expect(entryUseCase().getGroupContent(null).groups, isEmpty);

      final folder = await groupUseCase().createGroup(
        parentUuid: root.uuid,
        name: 'Folder',
      );
      await expectFailsOnFullDisk(
        () => groupUseCase().renameGroup(folder.uuid, 'Renamed'),
      );
      await expectFailsOnFullDisk(
        () => groupUseCase().deleteGroup(folder.uuid),
      );
      expect(entryUseCase().getGroupContent(null).groups.single.name, 'Folder');
    });

    test('the vault keeps its security settings', () async {
      await createVault();

      await expectFailsOnFullDisk(
        () => vaultUseCase().updateSecuritySettings(
          fastSecurity.copyWith(iterations: 2, cipher: VaultCipher.chaCha20),
          masterPassword: masterPassword,
        ),
      );

      final settings = vaultUseCase().getSecuritySettings();
      expect(settings.iterations, fastSecurity.iterations);
      expect(settings.cipher, fastSecurity.cipher);
    });
  });
}
