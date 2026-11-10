import 'package:freezed_annotation/freezed_annotation.dart';

part 'remote_vault.freezed.dart';

/// A vault stored on the synchronisation server. The server only knows the encrypted file.
@freezed
abstract class RemoteVault with _$RemoteVault {
  const factory RemoteVault({
    required String id,
    required String name,
    required int sizeBytes,
    required String contentSha256,
    required int version,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _RemoteVault;
}
