import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/autofill/autofill_request.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/autofill/autofill_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// Provides what Android asked when it opened the application, null outside of autofill.
/// Disposed with the screen that reads it, and invalidated whenever the screen starts or
/// comes back to the foreground: a request of a previous launch is never reused.
final autofillRequestProvider = FutureProvider.autoDispose<AutofillRequest?>((ref) {
  return ref.read(autofillUseCaseProvider).readRequest();
});

/// Closes the autofill window once Android has its answer, after locking the vault when
/// it is open. After a save, the plugin only sends the window to the background
/// (moveTaskToBack, without finish): the activity would stay alive and unlocked, and
/// would serve the same request again at the next launch.
///
/// When the plugin already finished the window (fill, cancel), the extra close is a
/// no-op for Android. Everything is read from [ref] before the first await: locking the
/// vault makes the router replace the screen, after which [ref] can no longer be used.
Future<void> closeAutofillWindow(WidgetRef ref) async {
  final isUnlocked = ref.read(vaultSessionProvider).status == VaultStatus.unlocked;
  final vaultUseCase = ref.read(vaultUseCaseProvider);

  if (isUnlocked) {
    await vaultUseCase.lock();
  }
  await SystemNavigator.pop();
}
