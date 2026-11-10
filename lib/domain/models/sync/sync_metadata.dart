import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_metadata.freezed.dart';

/// What the device remembers about the synchronisation of its vault.
@freezed
abstract class SyncMetadata with _$SyncMetadata {
  const factory SyncMetadata({
    /// Id of the vault on the server, null until the first synchronisation.
    String? remoteVaultId,

    /// Version of the server the device last synchronised with.
    int? lastVersion,
    DateTime? lastSyncAt,

    /// True when a local change has not been sent to the server yet.
    @Default(false) bool hasLocalChanges,
  }) = _SyncMetadata;
}
