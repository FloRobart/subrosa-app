import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/data/services/security/vault_envelope_service.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';

/// The decrypted vault, kept in memory only while the application is unlocked.
class OpenVault {
  OpenVault({
    required this.kdbxFile,
    required this.credentials,
    required this.file,
    required this.fileDigest,
    this.envelopeKey,
  });

  final KdbxFile kdbxFile;

  /// Kept to save the file and to open the remote copy during a synchronisation.
  /// Replaced through [replaceCredentials] when the master password changes.
  Credentials credentials;
  final VaultFileInfo file;

  /// Digest of the bytes this session last read from the file or wrote to it (see
  /// `vaultFileDigest`): a file with another digest was saved by another writer in
  /// between. Null for a file that does not exist yet.
  String? fileDigest;

  /// Key of the envelope sent to the synchronisation server, derived once per session
  /// from the credentials (an Argon2 derivation). Null until the first synchronisation.
  VaultEnvelopeKey? envelopeKey;

  /// The credentials replaced since the file was last known to open with [credentials],
  /// the oldest first.
  final List<Credentials> _replacedCredentials = [];

  /// The credentials the file on the disk may open with, the most likely first: a new
  /// master password only opens the file once a write succeeded.
  List<Credentials> get possibleFileCredentials => [
    credentials,
    ..._replacedCredentials.reversed,
  ];

  bool _isDisposed = false;

  /// True once the vault was locked: an operation still running on it must stop.
  bool get isDisposed => _isDisposed;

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

  /// The next write encrypts the file with [newCredentials]. The previous ones are kept
  /// until [wipeReplacedCredentials]: the file still opens with them.
  void replaceCredentials(Credentials newCredentials) {
    _replacedCredentials.add(credentials);
    _useCredentials(newCredentials);
  }

  /// Goes back to [previousCredentials] and wipes the ones that replaced them, when the
  /// file could not be written.
  void restoreCredentials(Credentials previousCredentials) {
    final abandonedCredentials = credentials;
    _replacedCredentials.remove(previousCredentials);
    _useCredentials(previousCredentials);
    abandonedCredentials.wipe();
  }

  void _useCredentials(Credentials newCredentials) {
    kdbxFile.credentials = newCredentials;
    credentials = newCredentials;
  }

  /// Wipes the credentials that no longer open the file. Called once a write started
  /// after [replaceCredentials] succeeded.
  void wipeReplacedCredentials() {
    for (final replaced in _replacedCredentials) {
      replaced.wipe();
    }
    _replacedCredentials.clear();
  }

  /// Forgets the decrypted content: the derived key, the protected values of the
  /// accounts and the key material of the credentials are overwritten with zeros, so
  /// that they do not stay in memory once the vault is locked. The Dart strings shown
  /// by the screens cannot be erased this way; they go with the garbage collector.
  ///
  /// A save in progress completes first: wiping the protected values while it runs
  /// would write a file whose secrets are all empty.
  Future<void> dispose() async {
    _isDisposed = true;
    await kdbxFile.wipeSecretsAfterSaves();
    wipeReplacedCredentials();
    _forgetEnvelopeKey();
  }

  /// Wipes the key of the envelope, if any.
  void _forgetEnvelopeKey() {
    envelopeKey?.wipe();
    envelopeKey = null;
  }
}
