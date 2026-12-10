import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/domain/use_cases/auth/code_entry/code_entry_usecase.dart';
import 'package:subrosa_app/ui/core/settings/sync_activation.dart';

/// Provides an instance of [CodeEntryViewModel].
final codeEntryViewModelProvider = Provider<CodeEntryViewModel>((ref) {
  return CodeEntryViewModel(
    codeEntryUseCase: ref.read(codeEntryUseCaseProvider),
    syncActivation: ref.read(syncActivationProvider),
  );
});

/// Logic of the code entry screen.
class CodeEntryViewModel {
  CodeEntryViewModel({
    required this.codeEntryUseCase,
    required this.syncActivation,
  });

  final CodeEntryUseCase codeEntryUseCase;
  final SyncActivation syncActivation;

  /// Confirms the code, then resumes the synchronisation paused while logged out.
  /// Returns false when the code is wrong or expired.
  /// Throws [SecureStorageUnavailableException] when the JWT cannot be kept.
  Future<bool> verifyCode(String code) async {
    final isLoggedIn = await _confirmCode(code);
    if (isLoggedIn) {
      await syncActivation.resumeAfterLogin();
    }

    return isLoggedIn;
  }

  Future<bool> _confirmCode(String code) async {
    try {
      return await codeEntryUseCase.verifyCode(code.trim());
    } on SecureStorageUnavailableException {
      rethrow;
    } catch (error) {
      return false;
    }
  }

  /// Turns the synchronisation on once logged in, when the login was started from its
  /// proposal. Throws the exceptions of the synchronisation when the server cannot list
  /// the vaults of the account.
  Future<SyncProposalAnswer> acceptSyncProposal() =>
      syncActivation.acceptProposal();
}
