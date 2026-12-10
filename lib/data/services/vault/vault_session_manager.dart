import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/vault/open_vault.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';

/// Provides the global state of the vault: which file is used and whether it is open.
final vaultSessionProvider =
    NotifierProvider<VaultSessionManager, VaultSession>(
      VaultSessionManager.new,
    );

/// Holds the decrypted vault while the application is unlocked. The screens observe
/// [VaultSession] and read the content through [openVault].
///
/// Locking takes the vault out of the session at once: the screens see it locked and
/// nothing new can start on it. Its secrets are wiped right after, once the save in
/// progress, if any, has written the file.
class VaultSessionManager extends Notifier<VaultSession> {
  OpenVault? _openVault;

  @override
  VaultSession build() {
    _loadConfiguredFile();
    return const VaultSession(status: VaultStatus.loading);
  }

  /// Looks up the file configured during a previous launch.
  Future<void> _loadConfiguredFile() async {
    final file = await ref
        .read(vaultFileRepositoryProvider)
        .getConfiguredFile();
    if (!ref.mounted) {
      return;
    }
    if (file == null) {
      state = VaultSession(
        status: VaultStatus.missing,
        revision: state.revision,
      );
      return;
    }

    state = VaultSession(
      status: VaultStatus.locked,
      file: file,
      revision: state.revision,
    );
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

  /// Grows at every change of the content, and never goes back, not even when the vault
  /// is locked: a synchronisation compares it before and after an upload, to know whether
  /// a change was saved in between.
  int get revision => state.revision;

  /// The file configured on this device, null when there is none.
  VaultFileInfo? get configuredFile => state.file;

  /// Remembers the file to open, without opening it.
  Future<void> setConfiguredFile(VaultFileInfo file) async {
    final previousVault = _detachOpenVault();
    state = VaultSession(
      status: VaultStatus.locked,
      file: file,
      revision: state.revision,
    );
    await previousVault?.dispose();
  }

  /// Keeps the decrypted vault in memory and tells the screens it is available.
  Future<void> setUnlocked(OpenVault vault) async {
    final previousVault = _detachOpenVault();
    _openVault = vault;
    state = VaultSession(
      status: VaultStatus.unlocked,
      file: vault.file,
      databaseName: vault.kdbxFile.body.meta.databaseName.get(),
      revision: state.revision,
    );
    await previousVault?.dispose();
  }

  /// Tells the screens that the content of the vault changed.
  void markModified() {
    state = state.copyWith(revision: state.revision + 1);
  }

  /// Forgets the decrypted content. The file stays configured for the next unlock.
  Future<void> lock() async {
    final vault = _detachOpenVault();
    state = VaultSession(
      status: VaultStatus.locked,
      file: state.file,
      revision: state.revision,
    );
    await vault?.dispose();
  }

  /// Forgets the decrypted content and the configured file.
  Future<void> forgetFile() async {
    final vault = _detachOpenVault();
    state = VaultSession(status: VaultStatus.missing, revision: state.revision);
    await vault?.dispose();
  }

  /// Takes the open vault out of the session, so that nothing new starts on it.
  OpenVault? _detachOpenVault() {
    final vault = _openVault;
    _openVault = null;

    return vault;
  }
}
