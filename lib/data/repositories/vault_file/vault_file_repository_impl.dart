import 'dart:io';
import 'dart:typed_data';

import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository_local.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';

/// Repository of the KeePass file on the disk.
class VaultFileRepositoryImpl implements VaultFileRepository {
  const VaultFileRepositoryImpl({required this.local});

  final VaultFileRepositoryLocal local;

  /// On a phone, the file picker only gives a temporary copy of the chosen file,
  /// so the file has to be imported into the private storage of the application.
  bool get _mustImportPickedFiles => Platform.isAndroid || Platform.isIOS;

  @override
  Future<VaultFileInfo?> getConfiguredFile() async {
    final file = await local.getConfiguredFile();
    if (file == null) {
      return null;
    }

    final exists = await local.exists(file);
    if (!exists) {
      await local.clearConfiguredFile();
      return null;
    }

    return file;
  }

  @override
  Future<void> setConfiguredFile(VaultFileInfo file) {
    return local.saveConfiguredFile(file);
  }

  @override
  Future<void> forgetConfiguredFile({required bool deleteFile}) async {
    final file = await local.getConfiguredFile();
    await local.clearConfiguredFile();

    if (deleteFile && file != null && !file.isExternal) {
      await local.deleteFile(file);
    }
  }

  @override
  Future<VaultFileInfo> createPrivateFile(String fileName) {
    return local.buildPrivateFile(fileName);
  }

  @override
  Future<List<VaultFileInfo>> listPrivateFiles() {
    return local.listPrivateFiles();
  }

  @override
  Future<VaultFileInfo?> pickExistingFile() async {
    final picked = await local.pickFile();
    if (picked == null) {
      return null;
    }

    final pickedPath = picked.path;
    if (!_mustImportPickedFiles && pickedPath != null) {
      return VaultFileInfo(
        path: pickedPath,
        name: picked.name,
        isExternal: true,
      );
    }

    try {
      final bytes = await picked.readAsBytes();
      return await local.importBytes(picked.name, bytes);
    } finally {
      await local.clearPickedFiles();
    }
  }

  @override
  Future<Uint8List> readBytes(VaultFileInfo file) {
    return local.readBytes(file);
  }

  @override
  Future<void> writeBytes(
    VaultFileInfo file,
    Uint8List bytes, {
    String? expectedDigest,
  }) {
    return local.writeBytes(file, bytes, expectedDigest: expectedDigest);
  }

  @override
  Future<bool> wasChangedOutsideApp(
    VaultFileInfo file, {
    required String currentDigest,
  }) {
    return local.wasChangedOutsideApp(file, currentDigest: currentDigest);
  }

  @override
  Future<void> deleteBackup(VaultFileInfo file) {
    return local.deleteBackup(file);
  }

  @override
  Future<bool> exportBytes(String fileName, Uint8List bytes) {
    return local.saveBytesWithDialog(fileName, bytes);
  }
}
