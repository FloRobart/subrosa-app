import 'dart:convert';

import 'package:logging/logging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';

final _logger = Logger('SyncLinkArchiveLocal');

/// The links with the server of the vaults this device used before the open one, kept in
/// the shared preferences: ids, versions, SHA-256 and salts of envelopes, never a secret.
///
/// The device follows a single link at a time, the one of the open vault. When the user
/// opens another file, the link of the previous vault is set aside here, under the uuid
/// of its root folder: opening that vault again finds its link back, instead of sending
/// it to the server as one more vault that the other devices would never see.
class SyncLinkArchiveLocal {
  const SyncLinkArchiveLocal();

  /* Fields of a link in the JSON */
  static const String _remoteVaultIdField = 'remoteVaultId';
  static const String _lastVersionField = 'lastVersion';
  static const String _lastContentSha256Field = 'lastContentSha256';
  static const String _lastSyncAtField = 'lastSyncAt';
  static const String _hasLocalChangesField = 'hasLocalChanges';
  static const String _envelopeSaltField = 'envelopeSalt';

  /// Sets [link] aside under the uuid of its local vault. A vault that was never
  /// synchronised has no link to keep.
  Future<void> archive(SyncMetadata link) async {
    final localVaultUuid = link.localVaultUuid;
    if (link.remoteVaultId == null || localVaultUuid == null) {
      return;
    }

    final links = await _readLinks();
    links[localVaultUuid] = _toJson(link);
    await _writeLinks(links);
  }

  /// Takes back the link set aside for the vault whose root folder is [localVaultUuid],
  /// null when there is none. The link leaves the archive: it is the link of the open
  /// vault again.
  Future<SyncMetadata?> take(String localVaultUuid) async {
    final links = await _readLinks();
    final link = links.remove(localVaultUuid);
    if (link == null) {
      return null;
    }

    await _writeLinks(links);
    try {
      return _fromJson(link, localVaultUuid);
    } on Object catch (error) {
      _logger.warning('Unreadable archived link, forgotten: $error');
      return null;
    }
  }

  /// Forgets the links to [remoteVaultId]: that vault was deleted from the server.
  Future<void> forgetLinksTo(String remoteVaultId) async {
    final links = await _readLinks();
    links.removeWhere((_, link) => link[_remoteVaultIdField] == remoteVaultId);
    await _writeLinks(links);
  }

  /// Forgets every link: the account and its vaults were deleted.
  Future<void> forgetAll() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.remove(SharedPreferencesKeys.syncArchivedLinks);
  }

  /*===========*/
  /* UTILITIES */
  /*===========*/
  /// The links set aside, by uuid of local vault. A value that cannot be read is
  /// dropped: the vaults it described are then treated like vaults never linked, which
  /// the user links again by choosing, never silently.
  Future<Map<String, Map<String, dynamic>>> _readLinks() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    final encodedLinks = sharedPreferences.getString(
      SharedPreferencesKeys.syncArchivedLinks,
    );
    if (encodedLinks == null) {
      return {};
    }

    try {
      final decodedLinks = jsonDecode(encodedLinks) as Map<String, dynamic>;
      return decodedLinks.map(
        (uuid, link) => MapEntry(uuid, Map<String, dynamic>.from(link as Map)),
      );
    } on Object catch (error) {
      _logger.warning('Unreadable archived links, forgotten: $error');
      return {};
    }
  }

  Future<void> _writeLinks(Map<String, Map<String, dynamic>> links) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setString(
      SharedPreferencesKeys.syncArchivedLinks,
      jsonEncode(links),
    );
  }

  static Map<String, dynamic> _toJson(SyncMetadata link) {
    return {
      _remoteVaultIdField: link.remoteVaultId,
      _lastVersionField: link.lastVersion,
      _lastContentSha256Field: link.lastContentSha256,
      _lastSyncAtField: link.lastSyncAt?.toIso8601String(),
      _hasLocalChangesField: link.hasLocalChanges,
      _envelopeSaltField: link.envelopeSalt,
    };
  }

  static SyncMetadata _fromJson(
    Map<String, dynamic> json,
    String localVaultUuid,
  ) {
    final lastSyncAt = json[_lastSyncAtField] as String?;

    return SyncMetadata(
      remoteVaultId: json[_remoteVaultIdField] as String?,
      lastVersion: json[_lastVersionField] as int?,
      lastContentSha256: json[_lastContentSha256Field] as String?,
      lastSyncAt: lastSyncAt == null ? null : DateTime.tryParse(lastSyncAt),
      /* A change of doubtful state is sent again: a merge costs less than a lost change */
      hasLocalChanges: json[_hasLocalChangesField] as bool? ?? true,
      envelopeSalt: json[_envelopeSaltField] as String?,
      localVaultUuid: localVaultUuid,
    );
  }
}
