import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// The store behind the preferences, to write in it like another Flutter engine does.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository_local.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';

void main() {
  const repository = SyncRepositoryLocal();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('keeps the metadata of the synchronisation', () async {
    final metadata = SyncMetadata(
      remoteVaultId: 'vault-1',
      lastVersion: 3,
      lastContentSha256:
          'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      lastSyncAt: DateTime.utc(2026, 11, 26, 9),
      hasLocalChanges: true,
      envelopeSalt: 'c2FsdA==',
      localVaultUuid: 'root-of-the-vault',
    );

    await repository.saveMetadata(metadata);

    expect(await repository.getMetadata(), metadata);
  });

  test(
    'sees a change flagged by the autofill window, which has its own cache',
    () async {
      await repository.saveMetadata(
        const SyncMetadata(remoteVaultId: 'vault-1', lastVersion: 3),
      );
      expect((await repository.getMetadata()).hasLocalChanges, isFalse);

      /* The autofill window, another Flutter engine of the same process, saves an account:
       it writes the flag in the preferences of the device, not in the cache read above */
      await SharedPreferencesStorePlatform.instance.setValue(
        'Bool',
        'flutter.${SharedPreferencesKeys.syncHasLocalChanges}',
        true,
      );

      expect((await repository.getMetadata()).hasLocalChanges, isTrue);
    },
  );
}
