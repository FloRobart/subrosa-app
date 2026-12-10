import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/group_content.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';

/// Provides the content of a folder (root when null), refreshed after each change of the vault.
/// Disposed with the screen of the folder: nothing read from the vault outlives the screens.
final groupContentProvider = Provider.autoDispose
    .family<GroupContent?, String?>((ref, groupUuid) {
      final session = ref.watch(vaultSessionProvider);
      if (session.status != VaultStatus.unlocked) {
        return null;
      }

      return ref.read(entryUseCaseProvider).getGroupContent(groupUuid);
    });
