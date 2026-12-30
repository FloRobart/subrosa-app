import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';

import '../../helpers/two_devices.dart';

/// Synchronisation of an account changed on two devices.
///
/// A custom field added on one device must reach the other one, whatever happens to
/// the account on that device: another change, a move to a folder, or an edit form
/// opened before the field arrived.
void main() {
  const fingerprint = EntryField(
    name: 'F-Droid empreinte SHA-256',
    value: '43:23:8D:51:2C:1E:5E:B2:D6:56:9F:4A:3A:FB:F5:52',
    isProtected: false,
  );

  late TwoDevices devices;
  late ProviderContainer deviceA;
  late ProviderContainer deviceB;
  late String rootUuid;
  late String folderUuid;
  late String accountUuid;

  EntryUseCase entries(ProviderContainer device) =>
      device.read(entryUseCaseProvider);

  EntryDetails accountOn(ProviderContainer device) =>
      entries(device).getEntryDetails(accountUuid)!;

  /// Opens the edit form of the account on [device], changes the draft with [edit] and
  /// saves it. [whileEditing] runs while the form is open.
  Future<void> editAccount(
    ProviderContainer device,
    EntryDraft Function(EntryDraft draft) edit, {
    Future<void> Function()? whileEditing,
  }) async {
    final initialEntry = accountOn(device);
    final draft = edit(initialEntry.toDraft());
    await whileEditing?.call();

    await devices.aMinuteLater(
      () => entries(
        device,
      ).updateEntry(accountUuid, draft, initialEntry: initialEntry),
    );
  }

  void disableHistory(ProviderContainer device) {
    final session = device.read(vaultSessionProvider.notifier);
    session.openVault.kdbxFile.body.meta.historyMaxItems.set(0);
  }

  EntryDraft addFingerprint(EntryDraft draft) =>
      draft.copyWith(customFields: const [fingerprint]);

  /// A vault with a folder and an account, shared by the two devices.
  setUp(() async {
    devices = TwoDevices();
    deviceA = devices.deviceA;
    deviceB = devices.deviceB;

    await devices.shareVault(
      fillVault: () async {
        rootUuid = entries(deviceA).getGroupContent(null).group.uuid;
        final folder = await deviceA
            .read(groupUseCaseProvider)
            .createGroup(parentUuid: rootUuid, name: 'Applications');
        folderUuid = folder.uuid;

        final account = await devices.aMinuteLater(
          () => entries(deviceA).createEntry(
            EntryDraft(
              title: 'SubRosa',
              username: 'user',
              password: 'initial password',
              url: '',
              notes: '',
              groupUuid: rootUuid,
            ),
          ),
        );
        accountUuid = account.uuid;
      },
    );
  });

  test('a field added along with a move to a folder reaches B', () async {
    await editAccount(
      deviceA,
      (draft) => addFingerprint(
        draft,
      ).copyWith(password: 'new password', groupUuid: folderUuid),
    );
    await devices.synchronize(deviceA);
    await devices.synchronize(deviceB);

    /* B sends its vault for another account: A must not lose the field either */
    await devices.aMinuteLater(
      () => entries(deviceB).createEntry(
        EntryDraft(
          title: 'Other',
          username: '',
          password: '',
          url: '',
          notes: '',
          groupUuid: rootUuid,
        ),
      ),
    );
    await devices.synchronize(deviceB);
    await devices.synchronize(deviceA);

    for (final device in [deviceA, deviceB]) {
      expect(accountOn(device).customFields, const [fingerprint]);
      expect(accountOn(device).password, 'new password');
      expect(accountOn(device).groupUuid, folderUuid);
    }
  });

  test('a field added on A survives a later change made on B', () async {
    await editAccount(deviceA, addFingerprint);
    await devices.synchronize(deviceA);
    await editAccount(
      deviceB,
      (draft) => draft.copyWith(notes: 'typed on B', groupUuid: folderUuid),
    );
    await devices.synchronize(deviceB);
    await devices.synchronize(deviceA);

    for (final device in [deviceA, deviceB]) {
      expect(accountOn(device).customFields, const [fingerprint]);
      expect(accountOn(device).notes, 'typed on B');
      expect(accountOn(device).groupUuid, folderUuid);
    }
  });

  test(
    'a field removed on A leaves B, even in a vault without history',
    () async {
      disableHistory(deviceA);
      disableHistory(deviceB);
      await editAccount(deviceA, addFingerprint);
      await devices.synchronize(deviceA);
      await devices.synchronize(deviceB);
      expect(accountOn(deviceB).customFields, const [fingerprint]);

      await editAccount(
        deviceA,
        (draft) => draft.copyWith(customFields: const []),
      );
      await devices.synchronize(deviceA);
      await devices.synchronize(deviceB);

      expect(accountOn(deviceB).customFields, isEmpty);
    },
  );

  test('a field which arrives while the form is open is kept', () async {
    await editAccount(
      deviceA,
      (draft) => addFingerprint(draft).copyWith(password: 'new password'),
    );
    await devices.synchronize(deviceA);

    await editAccount(
      deviceB,
      (draft) => draft.copyWith(notes: 'typed on B'),
      whileEditing: () => devices.synchronize(deviceB),
    );

    expect(accountOn(deviceB).customFields, const [fingerprint]);
    expect(accountOn(deviceB).password, 'new password');
    expect(accountOn(deviceB).notes, 'typed on B');
  });

  test('an account deleted while the form is open comes back', () async {
    await editAccount(
      deviceB,
      addFingerprint,
      whileEditing: () => entries(deviceB).deleteEntry(accountUuid),
    );

    expect(accountOn(deviceB).groupUuid, rootUuid);
    expect(accountOn(deviceB).customFields, const [fingerprint]);
  });
}
