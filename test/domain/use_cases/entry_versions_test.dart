import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/models/vault/entry_version.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

import '../../helpers/fake_vault_file_repository.dart';
import '../../helpers/test_container.dart';
import '../../helpers/two_devices.dart';

/// The previous versions of an account, read from the vault and restored in it.
void main() {
  const masterPassword = 'correct horse battery staple';
  const maskedCode = EntryField(
    name: 'Code (carte)',
    value: '1234',
    isProtected: true,
  );

  late ProviderContainer container;
  late String accountUuid;

  EntryUseCase entryUseCase() => container.read(entryUseCaseProvider);

  EntryDetails account() => entryUseCase().getEntryDetails(accountUuid)!;

  List<EntryVersion> previousVersions() =>
      entryUseCase().getPreviousVersions(accountUuid);

  KdbxEntry accountInFile() => container
      .read(vaultSessionProvider.notifier)
      .openVault
      .findEntry(accountUuid)!;

  Future<void> editAccount(EntryDraft Function(EntryDraft draft) edit) =>
      entryUseCase().updateEntry(accountUuid, edit(account().toDraft()));

  Future<void> reopenVault() async {
    final vaultUseCase = container.read(vaultUseCaseProvider);
    await vaultUseCase.lock();
    await vaultUseCase.unlock(masterPassword);
  }

  Future<String> createAccount(ProviderContainer device) async {
    final useCase = device.read(entryUseCaseProvider);
    final created = await useCase.createEntry(
      EntryDraft(
        title: 'Banque',
        username: 'me',
        password: 'first password',
        url: 'https://bank.example',
        notes: 'first notes',
        customFields: const [maskedCode],
        groupUuid: useCase.getGroupContent(null).group.uuid,
      ),
    );

    return created.uuid;
  }

  group('in a vault', () {
    setUp(() async {
      container = createTestContainer();
      await container
          .read(vaultUseCaseProvider)
          .createVault(masterPassword: masterPassword, security: fastSecurity);
      accountUuid = await createAccount(container);
    });

    test('are read from the file, with their masked fields', () async {
      expect(previousVersions(), isEmpty);
      await editAccount(
        (draft) => draft.copyWith(password: 'second', customFields: const []),
      );
      await editAccount((draft) => draft.copyWith(notes: 'second notes'));

      await reopenVault();

      final [notesVersion, firstVersion] = previousVersions();
      expect(notesVersion.replacedFields.single.value, 'first notes');
      expect(firstVersion.replacedFields.map((field) => field.value), [
        'first password',
        '1234',
      ]);
      expect(firstVersion.replacedFields.last, maskedCode);
    });

    test('are empty for an account which does not exist', () {
      expect(entryUseCase().getPreviousVersions('unknown'), isEmpty);
    });

    test('give back every field, and keep the replaced ones', () async {
      final firstState = account();
      await editAccount(
        (draft) => draft.copyWith(
          title: 'Ma banque',
          username: 'you',
          password: 'second password',
          url: '',
          notes: '',
          customFields: const [
            EntryField(name: 'Agence', value: 'Lyon', isProtected: false),
          ],
        ),
      );
      final secondState = account();

      await entryUseCase().restoreVersion(
        accountUuid,
        previousVersions().single,
      );
      await reopenVault();

      expect(account().fields, firstState.fields);
      expect(previousVersions().first.details.fields, secondState.fields);
      expect(previousVersions(), hasLength(2));
    });

    test('leave alone the folder and what SubRosa does not show', () async {
      await editAccount((draft) => draft.copyWith(password: 'second password'));
      final folder = await container
          .read(groupUseCaseProvider)
          .createGroup(parentUuid: account().groupUuid, name: 'Argent');
      await editAccount((draft) => draft.copyWith(groupUuid: folder.uuid));
      accountInFile()
        ..icon.set(KdbxIcon.Money)
        ..createBinary(
          isProtected: false,
          name: 'contract.pdf',
          bytes: Uint8List.fromList([1, 2, 3]),
        );

      await entryUseCase().restoreVersion(accountUuid, previousVersions().last);

      expect(account().password, 'first password');
      expect(account().groupUuid, folder.uuid);
      expect(account().iconIndex, KdbxIcon.Money.index);
      expect(accountInFile().binaryEntries, hasLength(1));
    });

    test('leave masked a field that was not masked yet', () async {
      const readableField = EntryField(
        name: 'Code PIN',
        value: '1234',
        isProtected: false,
      );
      final maskedField = readableField.copyWith(isProtected: true);
      await editAccount(
        (draft) => draft.copyWith(customFields: const [readableField]),
      );
      await editAccount((draft) => draft.copyWith(customFields: [maskedField]));
      await editAccount((draft) => draft.copyWith(customFields: const []));

      await entryUseCase().restoreVersion(
        accountUuid,
        previousVersions().first,
      );

      expect(account().customFields, [maskedField]);
    });

    test('change nothing when the file cannot be written', () async {
      await editAccount((draft) => draft.copyWith(password: 'second password'));
      final version = previousVersions().single;
      final files =
          container.read(vaultFileRepositoryProvider)
              as FakeVaultFileRepository;
      files.writeFailure = Exception('disk full');

      await expectLater(
        entryUseCase().restoreVersion(accountUuid, version),
        throwsException,
      );

      expect(account().password, 'second password');
      expect(previousVersions(), [version]);
    });

    test('cannot be restored in an account deleted for good', () async {
      await editAccount((draft) => draft.copyWith(password: 'second password'));
      final version = previousVersions().single;
      await entryUseCase().deleteEntry(accountUuid);
      await entryUseCase().deleteEntry(accountUuid);

      await expectLater(
        entryUseCase().restoreVersion(accountUuid, version),
        throwsA(isA<VaultObjectNotFoundException>()),
      );
    });
  });

  test('a version restored on a device reaches the other one', () async {
    final devices = TwoDevices();
    container = devices.deviceA;
    await devices.shareVault(
      fillVault: () async {
        accountUuid = await devices.aMinuteLater(
          () => createAccount(devices.deviceA),
        );
      },
    );
    await devices.aMinuteLater(
      () => editAccount((draft) => draft.copyWith(password: 'second password')),
    );
    await devices.synchronize(devices.deviceA);
    await devices.synchronize(devices.deviceB);

    container = devices.deviceB;
    await devices.aMinuteLater(
      () =>
          entryUseCase().restoreVersion(accountUuid, previousVersions().single),
    );
    await devices.synchronize(devices.deviceB);
    await devices.synchronize(devices.deviceA);

    for (final device in [devices.deviceA, devices.deviceB]) {
      container = device;
      expect(account().password, 'first password');
      expect(previousVersions().map((version) => version.details.password), [
        'second password',
        'first password',
      ]);
    }
  });
}
