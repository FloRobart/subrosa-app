import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/vault/open_vault.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';

/// Provides the global state of the vault: which file is used and whether it is open.
final vaultSessionProvider = NotifierProvider<VaultSessionManager, VaultSession>(
  VaultSessionManager.new,
);

/// Holds the decrypted vault while the application is unlocked. The screens observe
/// [VaultSession] and read the content through [openVault].
class VaultSessionManager extends Notifier<VaultSession> {
  OpenVault? _openVault;

  @override
  VaultSession build() {
    _loadConfiguredFile();
    return const VaultSession(status: VaultStatus.loading);
  }

  /// Looks up the file configured during a previous launch.
  Future<void> _loadConfiguredFile() async {
    final file = await ref.read(vaultFileRepositoryProvider).getConfiguredFile();
    if (!ref.mounted) {
      return;
    }
    if (file == null) {
      state = const VaultSession(status: VaultStatus.missing);
      return;
    }

    state = VaultSession(status: VaultStatus.locked, file: file);
  }

  /// The decrypted vault. Throws when the application is locked.
  OpenVault get openVault {
    final vault = _openVault;
    if (vault == null) {
      throw StateError('The vault is locked.');
    }

    return vault;
  }

  OpenVault? get openVaultOrNull => _openVault;

  bool get isUnlocked => _openVault != null;

  /// Grows at every change of the content. A synchronisation compares it before and
  /// after an upload, to know whether a change was saved in between.
  int get revision => state.revision;

  /// The file configured on this device, null when there is none.
  VaultFileInfo? get configuredFile => state.file;

  /// Remembers the file to open, without opening it.
  void setConfiguredFile(VaultFileInfo file) {
    _disposeOpenVault();
    state = VaultSession(status: VaultStatus.locked, file: file);
  }

  /// Keeps the decrypted vault in memory and tells the screens it is available.
  void setUnlocked(OpenVault vault) {
    _disposeOpenVault();
    _openVault = vault;
    state = VaultSession(
      status: VaultStatus.unlocked,
      file: vault.file,
      databaseName: vault.kdbxFile.body.meta.databaseName.get(),
    );
  }

  /// Tells the screens that the content of the vault changed.
  void markModified() {
    state = state.copyWith(revision: state.revision + 1);
  }

  /// Forgets the decrypted content. The file stays configured for the next unlock.
  void lock() {
    _disposeOpenVault();
    state = VaultSession(status: VaultStatus.locked, file: state.file);
  }

  /// Forgets the decrypted content and the configured file.
  void forgetFile() {
    _disposeOpenVault();
    state = const VaultSession(status: VaultStatus.missing);
  }

  void _disposeOpenVault() {
    _openVault?.dispose();
    _openVault = null;
  }
}
