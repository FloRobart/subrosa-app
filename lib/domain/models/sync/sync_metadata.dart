import 'dart:convert';
import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_metadata.freezed.dart';

/// What the device remembers about the synchronisation of its vault.
@freezed
abstract class SyncMetadata with _$SyncMetadata {
  const SyncMetadata._();

  const factory SyncMetadata({
    /// Id of the vault on the server, null until the first synchronisation.
    String? remoteVaultId,

    /// Version of the server the device last synchronised with.
    int? lastVersion,
    DateTime? lastSyncAt,

    /// True when a local change has not been sent to the server yet.
    @Default(false) bool hasLocalChanges,

    /// Salt of the key of the envelope sent to the server, base64. Kept so that every
    /// session of this device seals with the same salt and the other devices never
    /// derive a new key. Null until the first synchronisation.
    String? envelopeSalt,

    /// Uuid of the root folder of the local vault linked to [remoteVaultId]: another
    /// vault opened on this device is never sent over the remote one. Null until the
    /// first synchronisation, and for a link made by an earlier version of the
    /// application, which the next synchronisation checks against the remote file.
    String? localVaultUuid,
  }) = _SyncMetadata;

  Uint8List? get envelopeSaltBytes {
    final salt = envelopeSalt;
    if (salt == null) {
      return null;
    }

    return Uint8List.fromList(base64.decode(salt));
  }
}
