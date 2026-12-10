import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';
import 'package:subrosa_app/ui/core/settings/sync_activation.dart';

/// Provides an instance of [SyncProposalViewModel].
final syncProposalViewModelProvider = Provider<SyncProposalViewModel>((ref) {
  return SyncProposalViewModel(
    syncActivation: ref.read(syncActivationProvider),
  );
});

/// True while the proposal of the synchronisation is to be shown: in the application
/// itself, not in the autofill window, until the user answers it or turns the
/// synchronisation on. Hidden while the settings load, so that it never flashes.
final showSyncProposalProvider = Provider<bool>((ref) {
  if (ref.watch(appModeProvider) != AppMode.standard) {
    return false;
  }

  final settings = ref.watch(appSettingsProvider).value;
  if (settings == null) {
    return false;
  }

  return !settings.syncEnabled && !settings.syncProposalAnswered;
});

/// Logic of the proposal of the synchronisation shown at the top of the vault.
class SyncProposalViewModel {
  SyncProposalViewModel({required this.syncActivation});

  final SyncActivation syncActivation;

  /// Throws the exceptions of the synchronisation when the server cannot be reached.
  Future<SyncProposalAnswer> accept() => syncActivation.acceptProposal();

  Future<void> decline() => syncActivation.declineProposal();
}
