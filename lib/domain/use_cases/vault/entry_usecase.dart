import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/models/vault/kdbx_entry_mapper.dart';
import 'package:subrosa_app/data/models/vault/kdbx_group_mapper.dart';
import 'package:subrosa_app/data/models/vault/kdbx_keys.dart';
import 'package:subrosa_app/data/services/vault/open_vault.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/models/vault/entry_version.dart';
import 'package:subrosa_app/domain/models/vault/group_content.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_draft_merge.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_history.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// Provides an instance of [EntryUseCase].
final entryUseCaseProvider = Provider<EntryUseCase>((ref) {
  return EntryUseCase(
    session: ref.read(vaultSessionProvider.notifier),
    vaultUseCase: ref.read(vaultUseCaseProvider),
  );
});

/// Reads and edits the accounts of the open vault. Every change is saved at once.
class EntryUseCase {
  EntryUseCase({required this.session, required this.vaultUseCase});

  final VaultSessionManager session;
  final VaultUseCase vaultUseCase;

  /*=====*/
  /* GET */
  /*=====*/
  /// The content of a folder, the root folder when [groupUuid] is null.
  GroupContent getGroupContent(String? groupUuid) {
    final vault = session.openVault;
    final group = vault.findGroup(groupUuid);
    final recycleBinUuid = vault.kdbxFile.recycleBin?.uuid;

    final groups =
        group.groups
            .map((child) => child.toSummary(recycleBinUuid: recycleBinUuid))
            .toList()
          ..sort(_compareGroups);
    final entries = group.entries.map((entry) => entry.toSummary()).toList()
      ..sort(_compareEntries);

    return GroupContent(
      group: group.toSummary(recycleBinUuid: recycleBinUuid),
      breadcrumbs: group.breadcrumbs
          .map((parent) => parent.toSummary(recycleBinUuid: recycleBinUuid))
          .toList(),
      groups: groups,
      entries: entries,
    );
  }

  /// Every account outside the recycle bin, sorted by title.
  List<EntrySummary> getAllEntries() {
    final vault = session.openVault;

    return vault.rootGroup
        .getAllEntries()
        .where((entry) => !entry.isInRecycleBin())
        .map((entry) => entry.toSummary())
        .toList()
      ..sort(_compareEntries);
  }

  /// The accounts whose title, user name or URL contains [query].
  List<EntrySummary> searchEntries(String query) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return [];
    }

    return getAllEntries().where((entry) {
      return entry.title.toLowerCase().contains(normalizedQuery) ||
          entry.username.toLowerCase().contains(normalizedQuery) ||
          entry.url.toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  /// Every value of an account, null when it does not exist.
  EntryDetails? getEntryDetails(String uuid) {
    return session.openVault.findEntry(uuid)?.toDetails();
  }

  /// The previous versions of an account, the most recent first. Empty when the account
  /// was never changed, or does not exist.
  List<EntryVersion> getPreviousVersions(String uuid) {
    final entry = session.openVault.findEntry(uuid);
    if (entry == null) {
      return [];
    }

    return previousVersionsOf([
      for (final state in [...entry.history, entry]) state.toDetails(),
    ]);
  }

  /*========*/
  /* CREATE */
  /*========*/
  Future<EntryDetails> createEntry(EntryDraft draft) async {
    final vault = session.openVault;
    final group = vault.findGroup(draft.groupUuid);

    final entry = await vaultUseCase.saveChange(
      touchedObjects: [group],
      change: () {
        final entry = KdbxEntry.create(vault.kdbxFile, group);
        group.addEntry(entry);
        entry.applyDraft(draft);

        return entry;
      },
    );

    return entry.toDetails();
  }

  /*========*/
  /* UPDATE */
  /*========*/
  /// Saves [draft] into the account. [initialEntry] is the account as the form showed
  /// it when it opened: only what the user changed since then is written, and what a
  /// synchronisation brought meanwhile is kept. Without it, the draft replaces every
  /// value of the account.
  Future<EntryDetails> updateEntry(
    String uuid,
    EntryDraft draft, {
    EntryDetails? initialEntry,
  }) async {
    final vault = session.openVault;
    final entry = _findEntry(vault, uuid);

    final draftToSave = initialEntry == null
        ? draft
        : _bringUpToDate(draft, entry, initialEntry);
    final newGroup = vault.findGroup(draftToSave.groupUuid);

    await vaultUseCase.saveChange(
      touchedObjects: [entry, ?entry.parent, newGroup],
      change: () {
        entry.applyDraft(draftToSave);
        if (entry.parent?.uuid.uuid != draftToSave.groupUuid) {
          vault.kdbxFile.move(entry, newGroup);
        }
      },
    );

    return entry.toDetails();
  }

  /// An account deleted while the user was editing it comes back to the folder shown
  /// in the form, instead of being saved in the recycle bin.
  EntryDraft _bringUpToDate(
    EntryDraft draft,
    KdbxEntry entry,
    EntryDetails initialEntry,
  ) {
    final merged = draft.mergedWith(entry.toDetails(), initial: initialEntry);
    if (entry.isInRecycleBin()) {
      return merged.copyWith(groupUuid: draft.groupUuid);
    }

    return merged;
  }

  /// Gives back to an account every field it had in [version]. What it holds now goes to
  /// its history, from which it can be restored too.
  ///
  /// The rest stays as it is now: the folder, and what SubRosa does not show with the
  /// fields (icon, attachments, tags...). The user would not see that it changed too.
  /// A field that is masked now stays masked, see [previousVersionsOf].
  Future<void> restoreVersion(String uuid, EntryVersion version) async {
    final entry = _findEntry(session.openVault, uuid);

    await vaultUseCase.saveChange(
      touchedObjects: [entry],
      change: () => entry.applyDraft(version.details.toDraft()),
    );
  }

  /*========*/
  /* DELETE */
  /*========*/
  /// Moves the account to the recycle bin, or deletes it for good when it is already there.
  Future<void> deleteEntry(String uuid) async {
    final vault = session.openVault;
    final entry = _findEntry(vault, uuid);

    await vaultUseCase.saveChange(
      touchedObjects: [entry, ?entry.parent, ...recycleBinObjectsOf(vault)],
      change: () {
        if (entry.isInRecycleBin()) {
          vault.kdbxFile.deletePermanently(entry);
        } else {
          vault.kdbxFile.move(entry, recycleBinOf(vault));
        }
      },
    );
  }

  /*===========*/
  /* UTILITIES */
  /*===========*/
  /// True when a standard field of KeePass has this exact name, like `Password` or
  /// `Notes`: a custom field with the same name would replace its value.
  static bool isStandardFieldName(String name) {
    return KdbxKeys.standardKeys.contains(KdbxKey(name));
  }

  /// The recycle bin of the vault, created with a French name when it does not exist.
  static KdbxGroup recycleBinOf(OpenVault vault) {
    final existing = vault.kdbxFile.recycleBin;
    if (existing != null) {
      return existing;
    }

    final recycleBin = vault.kdbxFile.getRecycleBinOrCreate();
    recycleBin.name.set(Constantes.recycleBinGroupName);

    return recycleBin;
  }

  /// The folders a move to the recycle bin may change: the recycle bin and its parent,
  /// or the root folder, which receives the recycle bin when it does not exist yet.
  static List<KdbxGroup> recycleBinObjectsOf(OpenVault vault) {
    final recycleBin = vault.kdbxFile.recycleBin;

    return [vault.rootGroup, ?recycleBin, ?recycleBin?.parent];
  }

  KdbxEntry _findEntry(OpenVault vault, String uuid) {
    final entry = vault.findEntry(uuid);
    if (entry == null) {
      throw VaultObjectNotFoundException(uuid);
    }

    return entry;
  }

  static int _compareEntries(EntrySummary first, EntrySummary second) {
    return first.title.toLowerCase().compareTo(second.title.toLowerCase());
  }

  /// Folders by name, the recycle bin last.
  static int _compareGroups(GroupSummary first, GroupSummary second) {
    if (first.isRecycleBin != second.isRecycleBin) {
      return first.isRecycleBin ? 1 : -1;
    }

    return first.name.toLowerCase().compareTo(second.name.toLowerCase());
  }
}
