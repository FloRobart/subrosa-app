import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/domain/use_cases/web/web_session_usecase.dart';

/// Provides an instance of [VaultsViewModel].
final vaultsViewModelProvider = Provider<VaultsViewModel>((ref) {
  return VaultsViewModel(
    syncUseCase: ref.read(syncUseCaseProvider),
    vaultUseCase: ref.read(vaultUseCaseProvider),
    webSessionUseCase: ref.read(webSessionUseCaseProvider),
  );
});

/// Provides the vaults of the account, the one opened last in this browser first.
final accountVaultsProvider = FutureProvider.autoDispose<AccountVaults>((ref) {
  return ref.read(vaultsViewModelProvider).listVaults();
});

/// The vaults of the account, and the id of the one opened last in this browser.
typedef AccountVaults = ({List<RemoteVault> vaults, String? lastOpenedId});

/// Logic of the screen of the vaults of the account, where the web version opens,
/// creates or imports the vault of the page.
class VaultsViewModel {
  VaultsViewModel({
    required this.syncUseCase,
    required this.vaultUseCase,
    required this.webSessionUseCase,
  });

  final SyncUseCase syncUseCase;
  final VaultUseCase vaultUseCase;
  final WebSessionUseCase webSessionUseCase;

  /// Throws the exceptions of the synchronisation when the server cannot be reached.
  Future<AccountVaults> listVaults() async {
    final vaults = await syncUseCase.listRemoteVaults();
    final lastOpenedId = await webSessionUseCase.lastOpenedVaultId();

    return (
      vaults: [
        ...vaults.where((vault) => vault.id == lastOpenedId),
        ...vaults.where((vault) => vault.id != lastOpenedId),
      ],
      lastOpenedId: lastOpenedId,
    );
  }

  /// Downloads [vault] and unlocks it in the page with [masterPassword]: the router then
  /// shows it, and every change goes back to the server.
  /// Throws [InvalidMasterPasswordException] when the password does not open it,
  /// [Argon2UnavailableException] when the browser cannot derive its key, and the
  /// exceptions of the synchronisation when the server cannot be reached.
  Future<void> openVault(RemoteVault vault, String masterPassword) async {
    await syncUseCase.adoptRemoteVault(vault, masterPassword);
    await webSessionUseCase.rememberOpenedVault(vault.id);
  }

  /// Lets the user choose a KeePass file. Once unlocked, it is sent to the server as a
  /// new vault of the account. Returns false when the user cancelled.
  /// Throws [FileDialogException] when the browser cannot show its dialog.
  Future<bool> importVault() => vaultUseCase.importExistingVault();

  /// Throws when the server could not be told, once the browser forgot everything anyway.
  Future<void> logout() => webSessionUseCase.logout();
}
