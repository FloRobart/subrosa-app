import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kdbx/kdbx.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/data/services/vault/open_vault.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/utils/vault_file_digest.dart';

final _logger = Logger('VaultFileWriter');

/// Provides the single [VaultFileWriter] of the application.
final vaultFileWriterProvider = Provider<VaultFileWriter>((ref) {
  return VaultFileWriter(
    kdbxService: ref.read(kdbxServiceProvider),
    fileRepository: ref.read(vaultFileRepositoryProvider),
    session: ref.read(vaultSessionProvider.notifier),
  );
});

/// Writes the open vault into its file without losing what another writer saved.
///
/// The file may change behind the back of the session: the autofill window runs its own
/// copy of the application and saves the accounts it creates there, and on a computer
/// another KeePass application may edit the same file. The repository refuses to replace
/// a file whose digest is not the one the session last read or wrote; the content of the
/// file is then merged into the open vault, account by account like a synchronisation,
/// and the write is tried again.
class VaultFileWriter {
  VaultFileWriter({
    required this.kdbxService,
    required this.fileRepository,
    required this.session,
  });

  final KdbxService kdbxService;
  final VaultFileRepository fileRepository;
  final VaultSessionManager session;

  /// Writes tried before giving up, when another writer keeps saving the file.
  static const int _maxAttempts = 3;

  /// Encrypts the open vault into its file and returns the written bytes.
  /// Throws [VaultFileReplacedException] when the file now holds another database or
  /// opens with another password, and [VaultFileChangedException] when another writer
  /// keeps changing it: nothing is written in both cases.
  Future<Uint8List> write(OpenVault vault) async {
    for (var attempt = 1; attempt < _maxAttempts; attempt++) {
      try {
        return await _writeUnlessChanged(vault);
      } on VaultFileChangedException {
        _logger.info(
          'The vault file changed on the disk, merging it (attempt $attempt)',
        );
        await _mergeFileIntoVault(vault);
      }
    }

    return _writeUnlessChanged(vault);
  }

  /// The digest is updated inside the save, which the kdbx file serialises: the next
  /// save of the session always compares the file with the bytes written here.
  Future<Uint8List> _writeUnlessChanged(OpenVault vault) {
    return kdbxService.saveTo(vault.kdbxFile, (bytes) async {
      await fileRepository.writeBytes(
        vault.file,
        bytes,
        expectedDigest: vault.fileDigest,
      );
      vault.fileDigest = vaultFileDigest(bytes);
    });
  }

  /// Merges the content of the file into the open vault. The most recently modified
  /// version of each account wins, the other one goes to its history.
  Future<void> _mergeFileIntoVault(OpenVault vault) async {
    final diskBytes = await fileRepository.readBytes(vault.file);
    final diskFile = await _openWithVaultCredentials(diskBytes, vault);

    try {
      kdbxService.merge(vault.kdbxFile, diskFile);
    } on KdbxUnsupportedException {
      /* The root folders differ: the file holds another database */
      throw const VaultFileReplacedException();
    } finally {
      /* Disposed but not wiped: the merge shares its accounts with the open vault */
      diskFile.dispose();
    }

    vault.fileDigest = vaultFileDigest(diskBytes);
    session.markModified();
  }

  /// While a new master password is being saved, the file still opens with the previous
  /// one: another writer that changed the file does not know the new password.
  Future<KdbxFile> _openWithVaultCredentials(
    Uint8List bytes,
    OpenVault vault,
  ) async {
    for (final credentials in vault.possibleFileCredentials) {
      try {
        return await kdbxService.open(bytes, credentials);
      } on KdbxInvalidKeyException {
        _logger.fine('The file does not open with these credentials');
      }
    }

    throw const VaultFileReplacedException();
  }
}
