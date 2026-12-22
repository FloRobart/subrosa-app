import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/utils/browser_download.dart'
    if (dart.library.js_interop) 'package:subrosa_app/utils/browser_download_web.dart';
import 'package:subrosa_app/utils/vault_file_digest.dart';
import 'package:subrosa_app/utils/vault_file_name.dart';

/// A KeePass file chosen by the user: its name and its content.
typedef PickedVaultFile = ({String name, Uint8List bytes});

/// The vault files of the web version, kept in the memory of the page and nowhere else.
///
/// The vault comes from the server and goes back to it (see `SyncUseCase`): the browser
/// keeps no copy of it, neither in its storage nor in its cache. Closing or reloading
/// the page forgets everything, and the next visit downloads the vault again.
///
/// The content is copied in and out, so that the memory behaves like a file: what a
/// caller does with its bytes afterwards never changes the stored vault.
class VaultFileRepositoryWeb implements VaultFileRepository {
  VaultFileRepositoryWeb({
    Future<PickedVaultFile?> Function()? pickFile,
    void Function(String fileName, Uint8List bytes)? downloadFile,
  }) : _pickFile = pickFile ?? _pickWithBrowser,
       _downloadFile = downloadFile ?? downloadInBrowser;

  /// Start of the paths: they only name the files of [_contents].
  static const String _memoryFolder = 'memory:/';

  final Future<PickedVaultFile?> Function() _pickFile;
  final void Function(String fileName, Uint8List bytes) _downloadFile;

  /// The content of each file, by path.
  final Map<String, Uint8List> _contents = {};

  VaultFileInfo? _configuredFile;

  /// Numbers the paths, so that two vaults with the same name never share one.
  int _lastFileNumber = 0;

  @override
  Future<VaultFileInfo?> getConfiguredFile() async => _configuredFile;

  @override
  Future<void> setConfiguredFile(VaultFileInfo file) async {
    _configuredFile = file;
  }

  /// The content of the forgotten file goes with it, whatever [deleteFile]: the page
  /// never opens it again, the server keeps the vault.
  @override
  Future<void> forgetConfiguredFile({required bool deleteFile}) async {
    final file = _configuredFile;
    _configuredFile = null;
    if (file == null) {
      return;
    }

    _contents.remove(file.path);
  }

  @override
  Future<VaultFileInfo> createPrivateFile(String fileName) async {
    final safeName = sanitizeVaultFileName(fileName);
    _lastFileNumber++;

    return VaultFileInfo(
      path: '$_memoryFolder$_lastFileNumber/$safeName',
      name: safeName,
      isExternal: false,
    );
  }

  /// The web version lists the vaults of the server instead: the page keeps none.
  @override
  Future<List<VaultFileInfo>> listPrivateFiles() async => const [];

  /// The chosen file is copied into the memory of the page.
  /// Throws [FileDialogException] when the browser cannot show its dialog.
  @override
  Future<VaultFileInfo?> pickExistingFile() async {
    final picked = await _pickFile();
    if (picked == null) {
      return null;
    }

    final file = await createPrivateFile(picked.name);
    _contents[file.path] = Uint8List.fromList(picked.bytes);

    return file;
  }

  @override
  Future<Uint8List> readBytes(VaultFileInfo file) async {
    final content = _contents[file.path];
    if (content == null) {
      throw StateError('No vault in the memory of the page at ${file.path}.');
    }

    return Uint8List.fromList(content);
  }

  /// Throws [VaultFileChangedException] when the content no longer has
  /// [expectedDigest]: like on a disk, nothing is written then.
  @override
  Future<void> writeBytes(
    VaultFileInfo file,
    Uint8List bytes, {
    String? expectedDigest,
  }) async {
    final current = _contents[file.path];
    final changedMeanwhile =
        current != null &&
        expectedDigest != null &&
        vaultFileDigest(current) != expectedDigest;
    if (changedMeanwhile) {
      throw VaultFileChangedException(file.path);
    }

    _contents[file.path] = Uint8List.fromList(bytes);
  }

  /// No other application can reach the memory of the page.
  @override
  Future<bool> wasChangedOutsideApp(
    VaultFileInfo file, {
    required String currentDigest,
  }) async => false;

  /// The page keeps no previous version: there is nothing to remove.
  @override
  Future<void> deleteBackup(VaultFileInfo file) async {}

  /// The browser downloads the copy, into its download folder or where the user
  /// chooses: it never says whether the user cancelled.
  @override
  Future<bool> exportBytes(String fileName, Uint8List bytes) async {
    _downloadFile(fileName, bytes);
    return true;
  }

  /// Shows the file dialog of the browser, limited to the KeePass files.
  static Future<PickedVaultFile?> _pickWithBrowser() async {
    final PlatformFile? picked;
    try {
      picked = await FilePicker.pickFile(
        dialogTitle: 'Choisir un fichier KeePass',
        type: FileType.custom,
        allowedExtensions: [_keePassExtensionWithoutDot],
      );
    } on Object catch (error) {
      throw FileDialogException(error);
    }
    if (picked == null) {
      return null;
    }

    return (name: picked.name, bytes: await picked.readAsBytes());
  }

  /// `kdbx`: the file dialog wants the extensions without their dot.
  static final String _keePassExtensionWithoutDot = Constantes
      .vaultFileExtension
      .substring(1);
}
