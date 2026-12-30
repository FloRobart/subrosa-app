import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/entry_version.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';

/// Provides the previous versions of an account, refreshed after each change of the
/// vault. Disposed with the history screen: the old passwords it holds must not stay in
/// memory once the vault is locked.
final previousVersionsProvider = Provider.autoDispose
    .family<List<EntryVersion>, String>(_readPreviousVersions);

/// Provides the number of previous versions of an account. Unlike
/// [previousVersionsProvider], it does not keep the old passwords while the account is
/// on the screen.
final previousVersionCountProvider = Provider.autoDispose.family<int, String>(
  (ref, uuid) => _readPreviousVersions(ref, uuid).length,
);

List<EntryVersion> _readPreviousVersions(Ref ref, String uuid) {
  final session = ref.watch(vaultSessionProvider);
  if (session.status != VaultStatus.unlocked) {
    return const [];
  }

  return ref.read(entryUseCaseProvider).getPreviousVersions(uuid);
}
