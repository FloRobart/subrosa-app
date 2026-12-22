import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/data/models/vault/kdbx_group_mapper.dart';
import 'package:subrosa_app/data/services/vault/open_vault.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

/// Provides an instance of [GroupUseCase].
final groupUseCaseProvider = Provider<GroupUseCase>((ref) {
  return GroupUseCase(
    session: ref.read(vaultSessionProvider.notifier),
    vaultUseCase: ref.read(vaultUseCaseProvider),
  );
});

/// A folder with the names of its parents, for the folder pickers.
class GroupPath {
  const GroupPath({required this.group, required this.path});

  final GroupSummary group;

  /// `Racine / Perso / Banque`
  final String path;
}

/// Reads and edits the folders of the open vault. Every change is saved at once.
class GroupUseCase {
  GroupUseCase({required this.session, required this.vaultUseCase});

  final VaultSessionManager session;
  final VaultUseCase vaultUseCase;

  /*=====*/
  /* GET */
  /*=====*/
  /// Every folder outside the recycle bin with its path, root first.
  List<GroupPath> getGroupPaths() {
    final vault = session.openVault;
    final recycleBin = vault.kdbxFile.recycleBin;

    return vault.rootGroup
        .getAllGroups()
        .where((group) => !_isRecycleBinOrInside(group, recycleBin))
        .map(
          (group) => GroupPath(
            group: group.toSummary(recycleBinUuid: recycleBin?.uuid),
            path: group.breadcrumbs
                .map((parent) => parent.name.get() ?? '')
                .join(' / '),
          ),
        )
        .toList()
      ..sort((first, second) => first.path.compareTo(second.path));
  }

  /*========*/
  /* CREATE */
  /*========*/
  Future<GroupSummary> createGroup({
    required String? parentUuid,
    required String name,
  }) async {
    final vault = session.openVault;
    final parent = vault.findGroup(parentUuid);

    final group = await vaultUseCase.saveChange(
      touchedObjects: [parent],
      change: () =>
          vault.kdbxFile.createGroup(parent: parent, name: name.trim()),
    );

    return group.toSummary(recycleBinUuid: vault.kdbxFile.recycleBin?.uuid);
  }

  /*========*/
  /* UPDATE */
  /*========*/
  Future<void> renameGroup(String uuid, String name) async {
    final group = _findGroup(session.openVault, uuid);

    await vaultUseCase.saveChange(
      touchedObjects: [group],
      change: () => group.name.set(name.trim()),
    );
  }

  /*========*/
  /* DELETE */
  /*========*/
  /// True when [deleteGroup] deletes the folder for good: it is the recycle bin, or a
  /// folder already inside it. The other folders go to the recycle bin.
  bool deletesForGood(String uuid) {
    final vault = session.openVault;

    return _isRecycleBinOrInside(
      _findGroup(vault, uuid),
      vault.kdbxFile.recycleBin,
    );
  }

  /// Moves the folder and its content to the recycle bin, or deletes them for good
  /// when the folder is already there. The root folder cannot be deleted.
  Future<void> deleteGroup(String uuid) async {
    final vault = session.openVault;
    final group = _findGroup(vault, uuid);
    final parent = group.parent;
    if (parent == null) {
      throw StateError('The root folder cannot be deleted.');
    }

    await vaultUseCase.saveChange(
      touchedObjects: [
        group,
        parent,
        ...EntryUseCase.recycleBinObjectsOf(vault),
      ],
      change: () => _deleteOrRecycle(vault, group),
    );
  }

  void _deleteOrRecycle(OpenVault vault, KdbxGroup group) {
    if (_isRecycleBinOrInside(group, vault.kdbxFile.recycleBin)) {
      vault.kdbxFile.deletePermanently(group);
      return;
    }

    /* A file coming from another KeePass application may keep its recycle bin in any
       folder. The folder cannot go into a recycle bin it holds: the recycle bin is
       taken out of it first, to the root folder */
    final recycleBin = EntryUseCase.recycleBinOf(vault);
    if (recycleBin.isInGroup(group)) {
      vault.kdbxFile.move(recycleBin, vault.rootGroup);
    }
    vault.kdbxFile.move(group, recycleBin);
  }

  /*===========*/
  /* UTILITIES */
  /*===========*/
  KdbxGroup _findGroup(OpenVault vault, String uuid) {
    for (final group in vault.rootGroup.getAllGroups()) {
      if (group.uuid.uuid == uuid) {
        return group;
      }
    }

    throw VaultObjectNotFoundException(uuid);
  }

  bool _isRecycleBinOrInside(KdbxGroup group, KdbxGroup? recycleBin) {
    if (recycleBin == null) {
      return false;
    }

    return group.uuid == recycleBin.uuid || group.isInGroup(recycleBin);
  }
}
