import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';
import 'package:subrosa_app/data/repositories/sync/sync_link_archive_local.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';

void main() {
  const archive = SyncLinkArchiveLocal();

  final linkOfFirstVault = SyncMetadata(
    remoteVaultId: 'vault-1',
    lastVersion: 4,
    lastContentSha256:
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
    lastSyncAt: DateTime.utc(2026, 11, 25, 10),
    hasLocalChanges: true,
    envelopeSalt: 'c2FsdA==',
    localVaultUuid: 'root-of-first-vault',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'gives back a link set aside, once, under the uuid of its vault',
    () async {
      await archive.archive(linkOfFirstVault);

      expect(await archive.take('root-of-first-vault'), linkOfFirstVault);
      expect(
        await archive.take('root-of-first-vault'),
        isNull,
        reason: 'the link left the archive',
      );
    },
  );

  test('keeps nothing for a vault that was never synchronised', () async {
    await archive.archive(
      const SyncMetadata(
        hasLocalChanges: true,
        localVaultUuid: 'root-of-new-vault',
      ),
    );

    expect(await archive.take('root-of-new-vault'), isNull);
  });

  test(
    'forgets the links to a remote vault deleted from the server, and only them',
    () async {
      await archive.archive(linkOfFirstVault);
      await archive.archive(
        linkOfFirstVault.copyWith(
          remoteVaultId: 'vault-2',
          localVaultUuid: 'root-of-second-vault',
        ),
      );

      await archive.forgetLinksTo('vault-1');

      expect(await archive.take('root-of-first-vault'), isNull);
      expect(
        (await archive.take('root-of-second-vault'))?.remoteVaultId,
        'vault-2',
      );
    },
  );

  test('forgets every link once the account is deleted', () async {
    await archive.archive(linkOfFirstVault);

    await archive.forgetAll();

    expect(await archive.take('root-of-first-vault'), isNull);
  });

  test(
    'treats an unreadable archive as empty instead of failing the synchronisation',
    () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesKeys.syncArchivedLinks: 'not json',
      });

      expect(await archive.take('root-of-first-vault'), isNull);
    },
  );
}
