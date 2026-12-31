import 'package:kdbx/src/kdbx_dao.dart';
import 'package:kdbx/src/kdbx_file.dart';
import 'package:kdbx/src/kdbx_group.dart';
import 'package:kdbx/src/kdbx_object.dart';

/// Keeps only one recycle bin when a file receives another one.
///
/// A file only gets its recycle bin at its first deletion, and gets a new one after the
/// previous one was deleted for good: two files may each have their own. The merge names
/// at most one of them. The other one would become an ordinary group, and what the user
/// deleted would be back among the other entries.
///
/// Usage: [KdbxRecycleBinMerge.prepare] before the merge, then [apply] after it.
///
/// SubRosa patch.
class KdbxRecycleBinMerge {
  /// Must be created before the merge, which mixes the groups of the two files.
  KdbxRecycleBinMerge.prepare(this._file, KdbxFile other)
    : _separateRecycleBins = [
        ?_recycleBinOnlyIn(_file, other),
        ?_recycleBinOnlyIn(other, _file),
      ];

  final KdbxFile _file;

  /// The recycle bin of each file, when the other file does not hold it.
  final List<KdbxUuid> _separateRecycleBins;

  /// The recycle bin of [file], or null when [other] holds it too.
  ///
  /// A recycle bin that the other file holds as an ordinary group was replaced by the
  /// user, as KeePass 2 allows: this group must stay an ordinary one.
  static KdbxUuid? _recycleBinOnlyIn(KdbxFile file, KdbxFile other) {
    final recycleBin = file.recycleBin;
    if (recycleBin == null) {
      return null;
    }

    final isInOther =
        other.body.rootGroup.getAllGroups().findByUuid(recycleBin.uuid) != null;
    return isInOther ? null : recycleBin.uuid;
  }

  /// Puts what the two recycle bins hold in the one that the merged file names.
  void apply() {
    final groups = _file.body.rootGroup.getAllGroups();

    for (final uuid in _separateRecycleBins) {
      final separateRecycleBin = groups.findByUuid(uuid);
      if (separateRecycleBin != null &&
          separateRecycleBin != _file.recycleBin) {
        _uniteWithRecycleBin(separateRecycleBin);
      }
    }
  }

  void _uniteWithRecycleBin(KdbxGroup separateRecycleBin) {
    final recycleBin = _file.recycleBin;
    if (recycleBin != null) {
      _moveContent(from: separateRecycleBin, to: recycleBin);
    }

    final isEmpty =
        separateRecycleBin.groups.isEmpty && separateRecycleBin.entries.isEmpty;
    if (isEmpty) {
      /* Not recorded as a deletion: a device which still uses this recycle bin may have
         put something else in it */
      separateRecycleBin.parent!.internalRemoveGroup(separateRecycleBin);
      return;
    }

    /* The other file deleted its recycle bin for good, without knowing what this one
       holds */
    _file.body.meta.recycleBinUUID.set(separateRecycleBin.uuid);
    _file.refreshRecycleBin();
  }

  /// Moves everything that the recycle bin [from] holds into the recycle bin [to].
  ///
  /// The user did not move anything: the objects keep their dates, their history and the
  /// group they come from. An object restored meanwhile on another device leaves the
  /// recycle bin, and every device finds the same result on its own.
  void _moveContent({required KdbxGroup from, required KdbxGroup to}) {
    /* A group deleted on one device may hold the recycle bin of the other one */
    if (to.isInGroup(from)) {
      _file.move(to, _file.body.rootGroup);
    }

    for (final group in from.groups) {
      from.internalRemoveGroup(group);
      group.replaceParent(to);
      to.addGroup(group);
    }
    for (final entry in from.entries) {
      from.internalRemoveEntry(entry);
      entry.replaceParent(to);
      to.addEntry(entry);
    }
  }
}
