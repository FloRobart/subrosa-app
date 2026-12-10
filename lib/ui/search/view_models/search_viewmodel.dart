import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';

/// Provides the accounts matching a search, refreshed after each change of the vault.
/// Disposed with the search screen: nothing read from the vault outlives the screens.
final searchResultsProvider = Provider.autoDispose
    .family<List<EntrySummary>, String>((ref, query) {
      final session = ref.watch(vaultSessionProvider);
      if (session.status != VaultStatus.unlocked) {
        return [];
      }

      return ref.read(entryUseCaseProvider).searchEntries(query);
    });
