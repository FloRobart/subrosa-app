import 'dart:io';
import 'dart:typed_data';

import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/utils/vault_file_digest.dart';
import 'package:subrosa_app/utils/vault_file_name.dart';

/// Vault files kept in memory, so that the tests never touch the disk. Like the real
/// repository, a write keeps the previous content under the backup name, and refuses to
/// replace a file whose digest is not the expected one.
class FakeVaultFileRepository implements VaultFileRepository {
  static const String _privateFolder = '/memory/';

  final Map<String, Uint8List> files = {};
  VaultFileInfo? configured;

  /// Digest of the bytes the application last wrote, by path: a test changing [files]
  /// directly acts like another application.
  final Map<String, String> _writtenDigests = {};

  /// When set, every write fails with it, like a full disk would.
  Exception? writeFailure;

  @override
  Future<VaultFileInfo?> getConfiguredFile() async => configured;

  @override
  Future<void> setConfiguredFile(VaultFileInfo file) async {
    configured = file;
  }

  @override
  Future<void> forgetConfiguredFile({required bool deleteFile}) async {
    if (deleteFile && configured != null) {
      files.remove(configured!.path);
      files.remove(backupPathOf(configured!));
    }
    configured = null;
  }

  @override
  Future<VaultFileInfo> createPrivateFile(String fileName) async {
    final safeName = sanitizeVaultFileName(fileName);

    return VaultFileInfo(
      path: '$_privateFolder$safeName',
      name: safeName,
      isExternal: false,
    );
  }

  @override
  Future<List<VaultFileInfo>> listPrivateFiles() async {
    final paths =
        files.keys
            .where((path) => path.startsWith(_privateFolder))
            .where((path) => path.endsWith(Constantes.vaultFileExtension))
            .toList()
          ..sort();

    return [
      for (final path in paths)
        VaultFileInfo(
          path: path,
          name: path.substring(_privateFolder.length),
          isExternal: false,
        ),
    ];
  }

  @override
  Future<VaultFileInfo?> pickExistingFile() async => null;

  @override
  Future<Uint8List> readBytes(VaultFileInfo file) async {
    final bytes = files[file.path];
    if (bytes == null) {
      throw FileSystemException('Vault file not found', file.path);
    }

    return bytes;
  }

  @override
  Future<void> writeBytes(
    VaultFileInfo file,
    Uint8List bytes, {
    String? expectedDigest,
  }) async {
    final failure = writeFailure;
    if (failure != null) {
      throw failure;
    }

    final previous = files[file.path];
    if (previous != null &&
        expectedDigest != null &&
        vaultFileDigest(previous) != expectedDigest) {
      throw VaultFileChangedException(file.path);
    }

    if (previous != null) {
      files[backupPathOf(file)] = previous;
    }
    files[file.path] = bytes;
    _writtenDigests[file.path] = vaultFileDigest(bytes);
  }

  @override
  Future<bool> wasChangedOutsideApp(
    VaultFileInfo file, {
    required String currentDigest,
  }) async => _writtenDigests[file.path] != currentDigest;

  @override
  Future<void> deleteBackup(VaultFileInfo file) async {
    files.remove(backupPathOf(file));
  }

  @override
  Future<bool> exportBytes(String fileName, Uint8List bytes) async => true;

  /// Where the previous version of [file] is kept.
  String backupPathOf(VaultFileInfo file) =>
      '${file.path}${Constantes.vaultBackupExtension}';
}
