import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_state.freezed.dart';

/// Result of the last synchronisation attempt.
enum SyncStatus {
  /// The synchronisation is disabled or the user is not logged in.
  disabled,

  /// Everything is up to date.
  idle,
  syncing,

  /// The server could not be reached, the changes will be sent later.
  offline,

  /// The server refuses the requests for a while: the synchronisation is tried again
  /// by itself after a delay.
  serverBusy,

  /// The synchronisation is on, but the session of the account ended without the user
  /// asking for it (token expired, or refused by the server): nothing is sent until
  /// the user logs in again.
  needsLogin,

  /// The remote file is protected by another master password.
  needsRemotePassword,

  /// The open vault is linked to no vault of the server, while the account already
  /// keeps some: the user chooses between sending it and using one of the server.
  needsVaultChoice,
  error;

  /// True when the last synchronisation stopped on something only the user can solve
  /// or judge: the master password of the remote file, the choice of the vault of the
  /// server, or an error. Only a new synchronisation can tell that it is solved.
  bool get isFailure =>
      this == needsRemotePassword || this == needsVaultChoice || this == error;

  /// True when the synchronisation waits for the user: a failure of the last
  /// synchronisation, or a new login. The other statuses resolve by themselves, at the
  /// next change or return to the application.
  bool get waitsForUser => isFailure || this == needsLogin;
}

/// State of the synchronisation observed by the screens.
@freezed
abstract class SyncState with _$SyncState {
  const factory SyncState({
    required SyncStatus status,
    String? remoteVaultId,
    int? lastVersion,
    DateTime? lastSyncAt,

    /// True when a local change has not been sent to the server yet.
    @Default(false) bool hasLocalChanges,
    String? errorMessage,
  }) = _SyncState;
}
