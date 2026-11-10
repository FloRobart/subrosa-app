import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';

part 'vault_session.freezed.dart';

/// Lifecycle of the vault inside the application.
enum VaultStatus {
  /// The configured file is being looked up.
  loading,

  /// No file is configured yet: the user has to create or import one.
  missing,

  /// A file is configured but not opened.
  locked,

  /// The file is open and its content is available in memory.
  unlocked,
}

/// State of the vault observed by the screens. The decrypted content itself stays
/// in [VaultSessionManager], this state only tells whether it is available.
@freezed
abstract class VaultSession with _$VaultSession {
  const factory VaultSession({
    required VaultStatus status,
    VaultFileInfo? file,

    /// Incremented after each modification of the open vault, so that the screens rebuild.
    @Default(0) int revision,

    /// Name of the open database, shown in the header.
    String? databaseName,
  }) = _VaultSession;
}
