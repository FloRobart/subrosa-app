import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/utils/vault_file_digest.dart';
import 'package:subrosa_app/utils/vault_file_name.dart';
import 'package:synchronized/synchronized.dart';

final _logger = Logger('VaultFileRepositoryLocal');

/// Access to the KeePass files on the disk and to the file configured in the preferences.
class VaultFileRepositoryLocal {
  const VaultFileRepositoryLocal();

  /// One lock per file path: two writes of the same vault never overlap, and a read
  /// never sees a write in progress.
  static final Map<String, Lock> _fileLocks = {};

  static final Random _random = Random.secure();

  static Lock _lockOf(String filePath) {
    return _fileLocks.putIfAbsent(filePath, Lock.new);
  }

  /*=================*/
  /* CONFIGURED FILE */
  /*=================*/
  Future<VaultFileInfo?> getConfiguredFile() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    final filePath = sharedPreferences.getString(
      SharedPreferencesKeys.vaultFilePath,
    );
    if (filePath == null || filePath.isEmpty) {
      return null;
    }

    return VaultFileInfo(
      path: filePath,
      name: path.basename(filePath),
      isExternal:
          sharedPreferences.getBool(
            SharedPreferencesKeys.vaultFileIsExternal,
          ) ??
          false,
    );
  }

  Future<void> saveConfiguredFile(VaultFileInfo file) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setString(
      SharedPreferencesKeys.vaultFilePath,
      file.path,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.vaultFileIsExternal,
      file.isExternal,
    );
  }

  Future<void> clearConfiguredFile() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.remove(SharedPreferencesKeys.vaultFilePath);
    await sharedPreferences.remove(SharedPreferencesKeys.vaultFileIsExternal);
  }

  /*=================*/
  /* PRIVATE STORAGE */
  /*=================*/
  /// The folder of the vaults, inside the private storage of the application:
  /// no other application can read it, and it is excluded from the Android backups.
  /// On a computer the folder is readable by its owner only.
  Future<Directory> privateVaultsDirectory() async {
    final baseDirectory = await _privateBaseDirectory();
    final vaultsDirectory = Directory(
      path.join(baseDirectory.path, Constantes.vaultsFolderName),
    );
    await vaultsDirectory.create(recursive: true);
    await _restrictToOwner(vaultsDirectory.path, isDirectory: true);

    return vaultsDirectory;
  }

  /// On Windows the support directory lives in the roaming profile, which a domain
  /// copies to every computer of the user: the local profile keeps the vault here only.
  Future<Directory> _privateBaseDirectory() async {
    if (Platform.isWindows) {
      final localAppData = Platform.environment['LOCALAPPDATA'];
      if (localAppData != null && localAppData.isNotEmpty) {
        return Directory(
          path.join(localAppData, Constantes.windowsLocalFolderName),
        );
      }
    }

    return getApplicationSupportDirectory();
  }

  /// Describes a new file in the private storage. The name may come from outside the
  /// application (a file picker, the server): it is made safe first, then changed so
  /// that it does not overwrite another vault.
  Future<VaultFileInfo> buildPrivateFile(String fileName) async {
    final directory = await privateVaultsDirectory();
    final uniqueName = await _uniqueFileName(
      directory,
      sanitizeVaultFileName(fileName),
    );

    return _privateFile(directory, uniqueName);
  }

  /// The vault files of the private storage, sorted by name. The backups and the
  /// temporary files of the writes are left out.
  Future<List<VaultFileInfo>> listPrivateFiles() async {
    final directory = await privateVaultsDirectory();
    final files = <VaultFileInfo>[];

    await for (final entity in directory.list(followLinks: false)) {
      final fileName = path.basename(entity.path);
      if (entity is File && fileName.endsWith(Constantes.vaultFileExtension)) {
        files.add(_privateFile(directory, fileName));
      }
    }

    files.sort((first, second) => first.name.compareTo(second.name));
    return files;
  }

  /// Copies the content of a chosen file into the private storage.
  Future<VaultFileInfo> importBytes(String fileName, Uint8List bytes) async {
    final file = await buildPrivateFile(fileName);
    await writeBytes(file, bytes);

    return file;
  }

  /// A file inside the vaults folder. The check is a second barrier behind the name
  /// sanitisation: nothing can be written outside the folder, whatever the name.
  VaultFileInfo _privateFile(Directory directory, String fileName) {
    final filePath = path.join(directory.path, fileName);
    if (!path.isWithin(directory.path, filePath)) {
      throw ArgumentError.value(
        fileName,
        'fileName',
        'must stay inside the vaults folder',
      );
    }

    return VaultFileInfo(path: filePath, name: fileName, isExternal: false);
  }

  Future<String> _uniqueFileName(Directory directory, String fileName) async {
    final extension = path.extension(fileName);
    final baseName = path.basenameWithoutExtension(fileName);

    var candidate = fileName;
    var index = 1;
    while (await File(path.join(directory.path, candidate)).exists()) {
      candidate = '$baseName ($index)$extension';
      index++;
    }

    return candidate;
  }

  /*==============*/
  /* READ / WRITE */
  /*==============*/
  /// True when the file or the backup of its previous version exists: when the file
  /// disappeared (deleted or moved outside the application), [readBytes] puts the
  /// backup back in place.
  Future<bool> exists(VaultFileInfo file) async {
    final storagePath = await _storagePath(file);
    if (await File(storagePath).exists()) {
      return true;
    }

    return File(_backupPathOf(storagePath)).exists();
  }

  /// Reads the file, or its backup when a previous write was interrupted.
  Future<Uint8List> readBytes(VaultFileInfo file) {
    return _lockOf(file.path).synchronized(() => _readBytesLocked(file));
  }

  Future<Uint8List> _readBytesLocked(VaultFileInfo file) async {
    final storagePath = await _storagePath(file);
    final target = File(storagePath);
    if (await target.exists()) {
      return target.readAsBytes();
    }

    final backup = File(_backupPathOf(storagePath));
    if (await backup.exists()) {
      await backup.copy(storagePath);
      return target.readAsBytes();
    }

    throw FileSystemException('Vault file not found', file.path);
  }

  /// Writes the new content in a temporary file first, copies the previous version to
  /// the backup, then moves the temporary file over the vault, which replaces it in a
  /// single step: the vault is never half written, and never missing either.
  /// The writes of a same file are serialised, each one with its own temporary name.
  /// With [expectedDigest], a file changed by another writer is left untouched and
  /// [VaultFileChangedException] is thrown.
  Future<void> writeBytes(
    VaultFileInfo file,
    Uint8List bytes, {
    String? expectedDigest,
  }) {
    return _lockOf(
      file.path,
    ).synchronized(() => _writeBytesLocked(file, bytes, expectedDigest));
  }

  Future<void> _writeBytesLocked(
    VaultFileInfo file,
    Uint8List bytes,
    String? expectedDigest,
  ) async {
    final storagePath = await _storagePath(file);
    final target = File(storagePath);
    await target.parent.create(recursive: true);

    final temporary = File(_temporaryPathOf(storagePath));
    await temporary.writeAsBytes(bytes, flush: true);
    await _restrictToOwner(temporary.path, isDirectory: false);

    try {
      await _backUpCurrentContent(target, expectedDigest);
    } on VaultFileChangedException {
      await temporary.delete();
      rethrow;
    }

    await temporary.rename(storagePath);
    await _rememberWrittenDigest(file, vaultFileDigest(bytes));
    await _deleteStaleTemporaryFiles(storagePath);
  }

  /// True when [currentDigest] is not the digest of the bytes SubRosa last wrote in
  /// [file], or when it never wrote it. The preferences are read again from the device
  /// first: on Android, the autofill window writes the file and them from its own copy
  /// of the application.
  Future<bool> wasChangedOutsideApp(
    VaultFileInfo file, {
    required String currentDigest,
  }) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.reload();

    return sharedPreferences.getString(_writtenDigestKeyOf(file)) !=
        currentDigest;
  }

  /// The vault is already written: a failure here must not pass for a failed save. The
  /// file would then look changed by another application, which only costs a merge.
  Future<void> _rememberWrittenDigest(VaultFileInfo file, String digest) async {
    try {
      final sharedPreferences = await SharedPreferences.getInstance();
      await sharedPreferences.setString(_writtenDigestKeyOf(file), digest);
    } on Object catch (error) {
      _logger.warning('Digest of the written file not remembered: $error');
    }
  }

  static String _writtenDigestKeyOf(VaultFileInfo file) {
    return '${SharedPreferencesKeys.writtenVaultFileDigestPrefix}${file.path}';
  }

  /// Copies the current content of the vault to its backup, once checked against the
  /// digest the session expects. A vault that does not exist yet has nothing to keep.
  Future<void> _backUpCurrentContent(
    File target,
    String? expectedDigest,
  ) async {
    if (!await target.exists()) {
      return;
    }

    final currentBytes = await target.readAsBytes();
    if (expectedDigest != null &&
        vaultFileDigest(currentBytes) != expectedDigest) {
      throw VaultFileChangedException(target.path);
    }

    final backup = File(_backupPathOf(target.path));
    await backup.writeAsBytes(currentBytes, flush: true);
    await _restrictToOwner(backup.path, isDirectory: false);
  }

  Future<void> deleteBackup(VaultFileInfo file) {
    return _lockOf(file.path).synchronized(() async {
      final backup = File(_backupPathOf(await _storagePath(file)));
      if (await backup.exists()) {
        await backup.delete();
      }
    });
  }

  Future<void> deleteFile(VaultFileInfo file) {
    return _lockOf(file.path).synchronized(() async {
      final storagePath = await _storagePath(file);
      for (final filePath in [storagePath, _backupPathOf(storagePath)]) {
        final candidate = File(filePath);
        if (await candidate.exists()) {
          await candidate.delete();
        }
      }
      await _deleteStaleTemporaryFiles(storagePath);

      final sharedPreferences = await SharedPreferences.getInstance();
      await sharedPreferences.remove(_writtenDigestKeyOf(file));
    });
  }

  /// Where the content really lives: an external file chosen by the user may be a
  /// symbolic link, and the content must go where it points, not replace the link.
  Future<String> _storagePath(VaultFileInfo file) async {
    final link = Link(file.path);
    if (!await link.exists()) {
      return file.path;
    }

    final target = await link.target();
    if (path.isAbsolute(target)) {
      return path.normalize(target);
    }

    return path.normalize(path.join(path.dirname(file.path), target));
  }

  String _backupPathOf(String storagePath) {
    return '$storagePath${Constantes.vaultBackupExtension}';
  }

  /// A temporary name no other write can use, even from another process.
  String _temporaryPathOf(String storagePath) {
    final suffix = _random.nextInt(1 << 32).toRadixString(16).padLeft(8, '0');

    return '$storagePath.$suffix${Constantes.vaultTemporaryExtension}';
  }

  /// A temporary file left by an interrupted write holds a full copy of the vault:
  /// the ones of this file are removed once a write succeeded.
  Future<void> _deleteStaleTemporaryFiles(String storagePath) async {
    final fileName = path.basename(storagePath);
    final directory = Directory(path.dirname(storagePath));

    try {
      await for (final entity in directory.list(followLinks: false)) {
        final name = path.basename(entity.path);
        final isTemporaryOfThisFile =
            entity is File &&
            name.startsWith('$fileName.') &&
            name.endsWith(Constantes.vaultTemporaryExtension);
        if (isTemporaryOfThisFile) {
          await entity.delete();
        }
      }
    } on FileSystemException catch (error) {
      _logger.warning('Unable to clean the temporary files: $error');
    }
  }

  /// On a computer, the vault must not be readable by the other users of the machine.
  /// Android and iOS already isolate the private storage of each application.
  Future<void> _restrictToOwner(
    String filePath, {
    required bool isDirectory,
  }) async {
    if (!Platform.isLinux && !Platform.isMacOS) {
      return;
    }

    try {
      final mode = isDirectory ? '700' : '600';
      final result = await Process.run('chmod', [mode, filePath]);
      if (result.exitCode != 0) {
        _logger.warning('chmod $mode failed: ${result.stderr}');
      }
    } on ProcessException catch (error) {
      _logger.warning('chmod unavailable: $error');
    }
  }

  /*=========*/
  /* DIALOGS */
  /*=========*/
  /// Shows the file dialog of the platform. Null when the user cancelled.
  /// Throws [FileDialogException] when the dialog itself cannot be shown.
  Future<PlatformFile?> pickFile() {
    return _showDialog(
      () => FilePicker.pickFile(dialogTitle: 'Choisir un fichier KeePass'),
    );
  }

  /// On a phone the picker copies the chosen file in the cache of the application:
  /// that copy is removed once the content has been imported.
  Future<void> clearPickedFiles() async {
    try {
      await FilePicker.clearTemporaryFiles();
    } on Object catch (error) {
      /* Not supported on every platform, and never a reason to fail the import */
      _logger.fine('Temporary files of the picker not cleared: $error');
    }
  }

  /// Shows the save dialog of the platform and writes the bytes where the user chose.
  /// Returns false when cancelled. Throws [FileDialogException] when the dialog itself
  /// cannot be shown.
  Future<bool> saveBytesWithDialog(String fileName, Uint8List bytes) async {
    final savedUri = await _showDialog(
      () => FilePicker.saveFile(
        dialogTitle: 'Exporter le fichier KeePass',
        fileName: fileName,
        bytes: bytes,
      ),
    );
    if (savedUri == null) {
      return false;
    }

    /* On some desktops the dialog only returns the location: the bytes are written here */
    if (savedUri.scheme == 'file') {
      final savedFile = File(savedUri.toFilePath());
      final alreadyWritten =
          await savedFile.exists() && await savedFile.length() == bytes.length;
      if (!alreadyWritten) {
        await savedFile.writeAsBytes(bytes, flush: true);
      }
    }

    return true;
  }

  /// On Linux the dialogs come from the XDG desktop portal, a separate program reached
  /// over D-Bus: when it is missing, the call fails instead of showing anything. A
  /// cancelled dialog answers null and is not a failure.
  Future<T> _showDialog<T>(Future<T> Function() showDialog) async {
    try {
      return await showDialog();
    } on Object catch (error) {
      _logger.warning('File dialog unavailable: $error');
      throw FileDialogException(error);
    }
  }
}
