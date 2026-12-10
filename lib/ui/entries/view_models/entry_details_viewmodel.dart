import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';

/// Provides the details of an account, refreshed after each change of the vault.
/// Disposed with the last screen showing it: the password it holds must not stay in
/// memory once the vault is locked.
final entryDetailsProvider = Provider.autoDispose.family<EntryDetails?, String>(
  (ref, uuid) {
    final session = ref.watch(vaultSessionProvider);
    if (session.status != VaultStatus.unlocked) {
      return null;
    }

    return ref.read(entryUseCaseProvider).getEntryDetails(uuid);
  },
);
