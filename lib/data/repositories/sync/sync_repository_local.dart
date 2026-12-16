import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';

/// Synchronisation metadata stored in the shared preferences of the device.
class SyncRepositoryLocal {
  const SyncRepositoryLocal();

  /// The preferences are read again from the device first. On Android, the autofill
  /// window is a second copy of the application, with its own cache of the preferences:
  /// without this, the application would never see that an account saved from that
  /// window is waiting to be sent, and would believe itself up to date.
  Future<SyncMetadata> getMetadata() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.reload();
    final lastSyncAt = sharedPreferences.getString(
      SharedPreferencesKeys.syncLastAt,
    );

    return SyncMetadata(
      remoteVaultId: sharedPreferences.getString(
        SharedPreferencesKeys.syncVaultId,
      ),
      lastVersion: sharedPreferences.getInt(
        SharedPreferencesKeys.syncLastVersion,
      ),
      lastContentSha256: sharedPreferences.getString(
        SharedPreferencesKeys.syncLastContentSha256,
      ),
      lastSyncAt: lastSyncAt == null ? null : DateTime.tryParse(lastSyncAt),
      hasLocalChanges:
          sharedPreferences.getBool(
            SharedPreferencesKeys.syncHasLocalChanges,
          ) ??
          false,
      envelopeSalt: sharedPreferences.getString(
        SharedPreferencesKeys.syncEnvelopeSalt,
      ),
      localVaultUuid: sharedPreferences.getString(
        SharedPreferencesKeys.syncLocalVaultUuid,
      ),
    );
  }

  Future<void> saveMetadata(SyncMetadata metadata) async {
    await saveMetadataKeepingLocalChanges(metadata);

    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setBool(
      SharedPreferencesKeys.syncHasLocalChanges,
      metadata.hasLocalChanges,
    );
  }

  /// Saves everything but [SyncMetadata.hasLocalChanges], which keeps its stored value.
  Future<void> saveMetadataKeepingLocalChanges(SyncMetadata metadata) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await _setOrRemoveString(
      sharedPreferences,
      SharedPreferencesKeys.syncVaultId,
      metadata.remoteVaultId,
    );
    await _setOrRemoveString(
      sharedPreferences,
      SharedPreferencesKeys.syncLastAt,
      metadata.lastSyncAt?.toIso8601String(),
    );
    await _setOrRemoveString(
      sharedPreferences,
      SharedPreferencesKeys.syncEnvelopeSalt,
      metadata.envelopeSalt,
    );
    await _setOrRemoveString(
      sharedPreferences,
      SharedPreferencesKeys.syncLocalVaultUuid,
      metadata.localVaultUuid,
    );
    await _setOrRemoveString(
      sharedPreferences,
      SharedPreferencesKeys.syncLastContentSha256,
      metadata.lastContentSha256,
    );

    await _setOrRemoveInt(
      sharedPreferences,
      SharedPreferencesKeys.syncLastVersion,
      metadata.lastVersion,
    );
  }

  Future<void> markLocalChanges() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setBool(
      SharedPreferencesKeys.syncHasLocalChanges,
      true,
    );
  }

  Future<void> _setOrRemoveString(
    SharedPreferences sharedPreferences,
    String key,
    String? value,
  ) async {
    if (value == null) {
      await sharedPreferences.remove(key);
      return;
    }

    await sharedPreferences.setString(key, value);
  }

  Future<void> _setOrRemoveInt(
    SharedPreferences sharedPreferences,
    String key,
    int? value,
  ) async {
    if (value == null) {
      await sharedPreferences.remove(key);
      return;
    }

    await sharedPreferences.setInt(key, value);
  }
}
