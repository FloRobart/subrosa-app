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

  /// The remote file is protected by another master password.
  needsRemotePassword,
  error,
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
