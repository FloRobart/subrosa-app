import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository_local.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';

void main() {
  const local = SyncRepositoryLocal();
  const linkedMetadata = SyncMetadata(
    remoteVaultId: 'vault-1',
    lastVersion: 3,
    envelopeSalt: 'c2FsdA==',
    localVaultUuid: 'root-uuid',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saving the version of the server keeps the local changes waiting to be sent', () async {
    await local.saveMetadata(linkedMetadata.copyWith(hasLocalChanges: true));

    await local.saveMetadataKeepingLocalChanges(linkedMetadata.copyWith(lastVersion: 4));

    final metadata = await local.getMetadata();
    expect(metadata.lastVersion, 4);
    expect(metadata.hasLocalChanges, isTrue);
  });

  test('marks a local change without writing back the rest of the metadata', () async {
    await local.saveMetadata(linkedMetadata);

    await local.markLocalChanges();

    expect(await local.getMetadata(), linkedMetadata.copyWith(hasLocalChanges: true));
  });

  test('saving the whole metadata replaces the local changes too, and can forget the link', () async {
    await local.saveMetadata(linkedMetadata.copyWith(hasLocalChanges: true));

    await local.saveMetadata(const SyncMetadata());

    expect(await local.getMetadata(), const SyncMetadata());
  });
}
