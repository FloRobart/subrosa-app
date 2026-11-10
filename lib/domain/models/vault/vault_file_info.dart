import 'package:freezed_annotation/freezed_annotation.dart';

part 'vault_file_info.freezed.dart';

/// The KeePass file currently used by the application.
@freezed
abstract class VaultFileInfo with _$VaultFileInfo {
  const factory VaultFileInfo({
    /// Absolute path of the `.kdbx` file.
    required String path,

    /// File name shown to the user.
    required String name,

    /// True when the file lives outside the private storage of the application (desktop only).
    required bool isExternal,
  }) = _VaultFileInfo;
}
