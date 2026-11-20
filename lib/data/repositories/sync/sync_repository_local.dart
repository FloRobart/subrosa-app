import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';

/// Synchronisation metadata stored in the shared preferences of the device.
class SyncRepositoryLocal {
  const SyncRepositoryLocal();

  Future<SyncMetadata> getMetadata() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    final lastSyncAt = sharedPreferences.getString(SharedPreferencesKeys.syncLastAt);

    return SyncMetadata(
      remoteVaultId: sharedPreferences.getString(SharedPreferencesKeys.syncVaultId),
      lastVersion: sharedPreferences.getInt(SharedPreferencesKeys.syncLastVersion),
      lastSyncAt: lastSyncAt == null ? null : DateTime.tryParse(lastSyncAt),
      hasLocalChanges:
          sharedPreferences.getBool(SharedPreferencesKeys.syncHasLocalChanges) ?? false,
      envelopeSalt: sharedPreferences.getString(SharedPreferencesKeys.syncEnvelopeSalt),
      localVaultUuid: sharedPreferences.getString(SharedPreferencesKeys.syncLocalVaultUuid),
    );
  }

  Future<void> saveMetadata(SyncMetadata metadata) async {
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

    final lastVersion = metadata.lastVersion;
    if (lastVersion == null) {
      await sharedPreferences.remove(SharedPreferencesKeys.syncLastVersion);
    } else {
      await sharedPreferences.setInt(SharedPreferencesKeys.syncLastVersion, lastVersion);
    }

    await sharedPreferences.setBool(
      SharedPreferencesKeys.syncHasLocalChanges,
      metadata.hasLocalChanges,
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
}
