import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository_impl.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository_local.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository_web.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';

/// Provides an instance of [VaultFileRepository]. A browser has no file system: the
/// web version keeps the vault in the memory of the page only.
final vaultFileRepositoryProvider = Provider<VaultFileRepository>((ref) {
  if (kIsWeb) {
    return VaultFileRepositoryWeb();
  }

  return VaultFileRepositoryImpl(local: VaultFileRepositoryLocal());
});

/// Repository interface for the KeePass file on the disk.
abstract class VaultFileRepository {
  /// The file configured during a previous launch, null when there is none.
  Future<VaultFileInfo?> getConfiguredFile();

  /// Remembers [file] as the file to open at the next launch.
  Future<void> setConfiguredFile(VaultFileInfo file);

  /// Forgets the configured file. The file itself is deleted only when [deleteFile] is true.
  Future<void> forgetConfiguredFile({required bool deleteFile});

  /// Describes a new file in the private storage of the application. Nothing is written yet.
  Future<VaultFileInfo> createPrivateFile(String fileName);

  /// The vault files kept in the private storage of the application, sorted by name:
  /// a file the user stopped using stays there and can be opened again.
  Future<List<VaultFileInfo>> listPrivateFiles();

  /// Lets the user choose an existing KeePass file. On a phone the file is copied into
  /// the private storage of the application, on a computer it is used in place.
  Future<VaultFileInfo?> pickExistingFile();

  Future<Uint8List> readBytes(VaultFileInfo file);

  /// Writes the file safely: the previous version is kept as a backup, and the new one
  /// replaces it in a single step. When [expectedDigest] is given, the file is only
  /// replaced if its current content still has this digest (see `vaultFileDigest`):
  /// otherwise [VaultFileChangedException] is thrown and nothing is written.
  Future<void> writeBytes(
    VaultFileInfo file,
    Uint8List bytes, {
    String? expectedDigest,
  });

  /// True when the content of [file], whose digest is [currentDigest], is not the one
  /// SubRosa last wrote: another application changed it, or SubRosa never wrote it.
  Future<bool> wasChangedOutsideApp(
    VaultFileInfo file, {
    required String currentDigest,
  });

  /// Removes the backup of the previous version, after a change that must not leave an
  /// old copy behind: a new master password or weaker key derivation settings.
  Future<void> deleteBackup(VaultFileInfo file);

  /// Lets the user save a copy of the file where they want. Returns false when cancelled.
  Future<bool> exportBytes(String fileName, Uint8List bytes);
}
