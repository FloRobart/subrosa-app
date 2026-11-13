import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/domain/use_cases/auth/code_entry/code_entry_usecase.dart';

/// Provides an instance of [CodeEntryViewModel].
final codeEntryViewModelProvider = Provider<CodeEntryViewModel>((ref) {
  return CodeEntryViewModel(codeEntryUseCase: ref.read(codeEntryUseCaseProvider));
});

/// Logic of the code entry screen.
class CodeEntryViewModel {
  CodeEntryViewModel({required this.codeEntryUseCase});

  final CodeEntryUseCase codeEntryUseCase;

  /// Confirms the code. Returns false when it is wrong or expired.
  /// Throws [SecureStorageUnavailableException] when the JWT cannot be kept.
  Future<bool> verifyCode(String code) async {
    try {
      return await codeEntryUseCase.verifyCode(code.trim());
    } on SecureStorageUnavailableException {
      rethrow;
    } catch (error) {
      return false;
    }
  }
}
