import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/data/services/security/vault_envelope_service.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';

/// The decrypted vault, kept in memory only while the application is unlocked.
class OpenVault {
  OpenVault({
    required this.kdbxFile,
    required this.credentials,
    required this.file,
    this.envelopeKey,
  });

  final KdbxFile kdbxFile;

  /// Kept to save the file and to open the remote copy during a synchronisation.
  /// Replaced when the user changes the master password.
  Credentials credentials;
  final VaultFileInfo file;

  /// Key of the envelope sent to the synchronisation server, derived once per session
  /// from the credentials (an Argon2 derivation). Null until the first synchronisation.
  VaultEnvelopeKey? envelopeKey;

  KdbxGroup get rootGroup => kdbxFile.body.rootGroup;

  /// Finds a folder by its uuid, the root folder when [uuid] is null or unknown.
  KdbxGroup findGroup(String? uuid) {
    if (uuid == null) {
      return rootGroup;
    }

    return rootGroup.getAllGroups().firstWhere(
      (group) => group.uuid.uuid == uuid,
      orElse: () => rootGroup,
    );
  }

  /// Finds an account by its uuid, null when it does not exist.
  KdbxEntry? findEntry(String uuid) {
    for (final entry in rootGroup.getAllEntries()) {
      if (entry.uuid.uuid == uuid) {
        return entry;
      }
    }

    return null;
  }

  /// Forgets the decrypted content: the derived key, the protected values of the
  /// accounts and the key material of the credentials are overwritten with zeros, so
  /// that they do not stay in memory once the vault is locked. The Dart strings shown
  /// by the screens cannot be erased this way; they go with the garbage collector.
  void dispose() {
    kdbxFile.wipeSecrets();
    envelopeKey?.wipe();
    envelopeKey = null;
  }
}
