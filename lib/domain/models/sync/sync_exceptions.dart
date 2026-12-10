import 'package:subrosa_app/domain/models/sync/remote_vault.dart';

/// The server holds a version the device has not seen: [currentVault] describes it.
class SyncConflictException implements Exception {
  const SyncConflictException(this.currentVault);

  final RemoteVault currentVault;
}

/// The server cannot be reached.
class SyncOfflineException implements Exception {
  const SyncOfflineException();
}

/// The user has no FlorAccess account open on this device.
class SyncNotLoggedInException implements Exception {
  const SyncNotLoggedInException();
}

/// The remote file is protected by another master password than the local one.
class SyncRemotePasswordException implements Exception {
  const SyncRemotePasswordException();
}

/// The remote file does not come from the same database as the local one, or the local
/// file is not the one linked to the remote vault: nothing is merged nor sent.
class SyncUnrelatedVaultException implements Exception {
  const SyncUnrelatedVaultException();
}

/// The open vault is linked to no vault of the server, while the account already keeps
/// some: sending it as one more vault would split the vault of the user in two copies
/// that no longer share their changes. The user chooses: send it, or use a vault of the
/// server on this device.
class SyncVaultChoiceRequiredException implements Exception {
  const SyncVaultChoiceRequiredException();
}

/// The server has no vault with the id the device is linked to: it was deleted, from
/// another device for example, or belongs to another account.
class SyncRemoteVaultNotFoundException implements Exception {
  const SyncRemoteVaultNotFoundException();
}

/// The vault was locked while the synchronisation was running: it stops there, and the
/// changes not sent yet stay pending for the next synchronisation.
class SyncCancelledException implements Exception {
  const SyncCancelledException();
}

/// The server already has a vault with the name of the new remote vault.
class SyncNameTakenException implements Exception {
  const SyncNameTakenException();
}

/// The account already has the maximum number of vaults the server accepts.
class SyncVaultLimitException implements Exception {
  const SyncVaultLimitException();
}

/// The vault is larger than what the server accepts.
class SyncLocalFileTooLargeException implements Exception {
  const SyncLocalFileTooLargeException();
}

/// The vaults of the account would weigh more than what the server keeps for one
/// account: nothing was sent.
class SyncAccountStorageFullException implements Exception {
  const SyncAccountStorageFullException();
}

/// The server gave up waiting for the vault: the connection of the device is too slow
/// to send it within the time the server allows.
class SyncUploadTooSlowException implements Exception {
  const SyncUploadTooSlowException();
}

/// The server is overloaded or limits the requests of this device for a while: the
/// synchronisation is tried again later.
class SyncServerBusyException implements Exception {
  const SyncServerBusyException(this.retryAfter);

  /// The delay the server asked for (Retry-After header), null when it gave none.
  final Duration? retryAfter;
}

/// The server returned a version older than the one this device already synchronised:
/// either the server was restored from a backup, or someone is replaying an old file.
/// Nothing is merged until the user checks the server and links the vault again.
class SyncRollbackException implements Exception {
  const SyncRollbackException({
    required this.remoteVersion,
    required this.lastVersion,
  });

  final int remoteVersion;
  final int lastVersion;
}

/// The server sent an envelope sealed as an older version than the one it announces. The
/// version sealed in the envelope cannot be forged, unlike the announced one: the server
/// replays an old file, or was restored from a backup. Nothing is merged.
class SyncReplayedVersionException implements Exception {
  const SyncReplayedVersionException({
    required this.sealedVersion,
    required this.announcedVersion,
  });

  final int sealedVersion;
  final int announcedVersion;
}

/// The server keeps the vault in an envelope of a version this application does not
/// read: sealed by a newer SubRosa, or by a build older than the first release.
class SyncUnsupportedEnvelopeException implements Exception {
  const SyncUnsupportedEnvelopeException();
}

/// The remote file is larger than what the application accepts to decrypt.
class SyncRemoteFileTooLargeException implements Exception {
  const SyncRemoteFileTooLargeException(this.maxBytes);

  final int maxBytes;
}

/// The server answered an error.
class SyncServerException implements Exception {
  const SyncServerException(this.statusCode, this.message);

  final int? statusCode;
  final String message;

  @override
  String toString() => 'SyncServerException($statusCode, $message)';
}

/// The remote file and the local one have different master passwords and both are
/// known: the user chooses which one the merged vault keeps. [remoteKeyIsNewer] says
/// which password was changed most recently, proposed by default.
class SyncPasswordChoiceException implements Exception {
  const SyncPasswordChoiceException({
    required this.remoteKeyIsNewer,
    this.remoteKeyChangedAt,
    this.localKeyChangedAt,
  });

  final bool remoteKeyIsNewer;
  final DateTime? remoteKeyChangedAt;
  final DateTime? localKeyChangedAt;
}
