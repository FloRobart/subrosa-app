import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/use_cases/auth/login/login_usecase.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';

/// Provides an instance of [AccountViewModel].
final accountViewModelProvider = Provider<AccountViewModel>((ref) {
  return AccountViewModel(
    loginUseCase: ref.read(loginUseCaseProvider),
    syncUseCase: ref.read(syncUseCaseProvider),
    settingsController: ref.read(appSettingsProvider.notifier),
  );
});

/// Provides the vaults of the user on the server.
final remoteVaultsProvider = FutureProvider.autoDispose<List<RemoteVault>>((ref) {
  return ref.read(syncUseCaseProvider).listRemoteVaults();
});

/// Logic of the account and synchronisation screen.
class AccountViewModel {
  AccountViewModel({
    required this.loginUseCase,
    required this.syncUseCase,
    required this.settingsController,
  });

  final LoginUseCase loginUseCase;
  final SyncUseCase syncUseCase;
  final AppSettingsController settingsController;

  Future<void> logout() async {
    await loginUseCase.logout();
    await syncUseCase.refreshState();
  }

  Future<void> setSyncEnabled(bool enabled) async {
    await settingsController.change((settings) => settings.copyWith(syncEnabled: enabled));
    await syncUseCase.refreshState();
    if (enabled) {
      await syncUseCase.synchronize();
    }
  }

  Future<SyncOutcome> synchronize({String? remotePassword, bool? keepRemotePassword}) {
    return syncUseCase.synchronize(
      remotePassword: remotePassword,
      keepRemotePassword: keepRemotePassword,
    );
  }

  Future<void> refreshState() => syncUseCase.refreshState();

  Future<void> adoptRemoteVault(RemoteVault vault, String masterPassword) {
    return syncUseCase.adoptRemoteVault(vault, masterPassword);
  }

  Future<void> unlinkRemoteVault() => syncUseCase.unlinkRemoteVault();

  Future<void> deleteRemoteVault(RemoteVault vault) =>
      syncUseCase.deleteRemoteVault(vault.id);
}
