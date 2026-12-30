import 'package:kdbx/kdbx.dart';
import 'package:kdbx/src/internal/extension_utils.dart';
import 'package:kdbx/src/kdbx_entry.dart';
import 'package:kdbx/src/kdbx_format.dart';
import 'package:kdbx/src/kdbx_xml.dart';
import 'package:logging/logging.dart';
import 'package:meta/meta.dart';
import 'package:xml/xml.dart';

import 'kdbx_object.dart';

final _logger = Logger('kdbx_group');

class KdbxGroup extends KdbxObject {
  KdbxGroup.create({
    required KdbxReadWriteContext ctx,
    required KdbxGroup? parent,
    required String? name,
  }) : super.create(
         ctx,
         parent?.file,
         KdbxXml.NODE_GROUP,
         parent,
       ) {
    this.name.set(name);
    icon.set(KdbxIcon.Folder);
    expanded.set(true);
  }

  KdbxGroup.read(KdbxReadWriteContext ctx, KdbxGroup? parent, XmlElement node)
    : super.read(ctx, parent, node) {
    node
        .findElements(KdbxXml.NODE_GROUP)
        .map((el) => KdbxGroup.read(ctx, this, el))
        .forEach(_groups.add);
    node
        .findElements('Entry')
        .map((el) => KdbxEntry.read(ctx, this, el))
        .forEach(_entries.add);
  }

  @override
  XmlElement toXml() {
    final el = super.toXml();
    XmlUtils.removeChildrenByName(el, 'Group');
    XmlUtils.removeChildrenByName(el, 'Entry');
    el.children.addAll(groups.map((g) => g.toXml()));
    el.children.addAll(_entries.map((e) => e.toXml()));
    return el;
  }

  /// Returns all groups plus this group itself.
  List<KdbxGroup> getAllGroups() => groups
      .expand((g) => g.getAllGroups())
      .followedBy([this])
      .toList(growable: false);

  /// Returns all entries of this group and all sub groups.
  List<KdbxEntry> getAllEntries() =>
      getAllGroups().expand((g) => g.entries).toList(growable: false);

  /// Returns all groups and entries. (Including the group itself).
  Iterable<KdbxObject> getAllGroupsAndEntries() => <KdbxObject>[this]
      .followedBy(entries)
      .followedBy(groups.expand((g) => g.getAllGroupsAndEntries()));

  List<KdbxGroup> get groups => List.unmodifiable(_groups);
  final List<KdbxGroup> _groups = [];

  List<KdbxEntry> get entries => List.unmodifiable(_entries);
  final List<KdbxEntry> _entries = [];

  void addEntry(KdbxEntry entry) {
    if (entry.parent != this) {
      throw StateError(
        'Invalid operation. Trying to add entry which is already in another group.',
      );
    }
    assert(
      _entries.findByUuid(entry.uuid) == null,
      'must not already be in this group.',
    );
    _modifyKeepingDate(() => _entries.add(entry));
  }

  void addGroup(KdbxGroup group) {
    if (group.parent != this) {
      throw StateError(
        'Invalid operation. Trying to add group which is already in another group.',
      );
    }
    _modifyKeepingDate(() => _groups.add(group));
  }

  /// SubRosa patch: a move has its own date, see [_modifyKeepingDate].
  @override
  @internal
  void internalChangeParent(KdbxGroup? parent) =>
      _modifyKeepingDate(() => super.internalChangeParent(parent));

  /// Changes something which is not the content of this group: what it holds, or where
  /// it is.
  ///
  /// SubRosa patch: the modification date only tells when the name, the notes, the icon
  /// or the settings last changed, because the most recent ones win when two files are
  /// merged. Upstream dated any change: a device which added an entry to this group, or
  /// only received one, brought back its old name after another device renamed it.
  void _modifyKeepingDate(void Function() change) {
    final modificationTime = times.lastModificationTime.get();
    modify(change);
    times.lastModificationTime.set(modificationTime);
  }

  /// returns all parents recursively including this group.
  List<KdbxGroup> get breadcrumbs => [...?parent?.breadcrumbs, this];

  StringNode get name => StringNode(this, 'Name');

  StringNode get notes => StringNode(this, 'Notes');

  //  String get name => text('Name') ?? '';
  BooleanNode get expanded => BooleanNode(this, 'IsExpanded');

  StringNode get defaultAutoTypeSequence =>
      StringNode(this, 'DefaultAutoTypeSequence');

  BooleanNode get enableAutoType => BooleanNode(this, 'EnableAutoType');

  BooleanNode get enableSearching => BooleanNode(this, 'EnableSearching');

  UuidNode get lastTopVisibleEntry => UuidNode(this, 'LastTopVisibleEntry');

  /// Merges the version of another file into this group: the last change of its content
  /// and its last move, which may come from two different files, then what it holds.
  @override
  void merge(MergeContext mergeContext, KdbxGroup other) {
    assertSameUuid(other, 'merge');
    final lastMove = times.lastMoveWith(other.times);

    final isOtherMoreRecent = other.wasModifiedAfter(this);
    if (isOtherMoreRecent) {
      _logger.finest('merge: other group was modified $uuid');
      _overwriteFrom(mergeContext, other);
    }
    _mergeCarriedSettingsOf(other, isOtherMoreRecent: isOtherMoreRecent);

    /* SubRosa patch: the most recent content may come with an older place. Upstream took
       its date too: the move made in this file then looked old, and no other file
       followed it */
    times.locationChanged.set(lastMove);
    _mergeSubObjects<KdbxGroup>(
      mergeContext,
      _groups,
      other._groups,
      importToHere: (other) =>
          KdbxGroup.create(ctx: ctx, parent: this, name: other.name.get())
            ..forceSetUuid(other.uuid)
            ..let((x) => addGroup(x))
            .._overwriteFrom(mergeContext, other),
    );
    _mergeSubObjects<KdbxEntry>(
      mergeContext,
      _entries,
      other._entries,
      importToHere: (other) => other.cloneInto(this),
    );
    mergeContext.markAsMerged(this);
  }

  /// Merges what other applications attach to a group and SubRosa only carries from one
  /// file to another: its tags and its custom data. The most recent version wins, except
  /// when it has none.
  ///
  /// SubRosa patch: until patch 20, a device left them out of the groups it received. A
  /// group has no history to tell whether they were lost or removed: they are kept.
  void _mergeCarriedSettingsOf(
    KdbxGroup other, {
    required bool isOtherMoreRecent,
  }) {
    for (final (setting, otherSetting) in [
      (StringNode(this, 'Tags'), StringNode(other, 'Tags')),
      (
        XmlContentNode(this, KdbxXml.NODE_CUSTOM_DATA),
        XmlContentNode(other, KdbxXml.NODE_CUSTOM_DATA),
      ),
    ]) {
      final isOtherWanted = isOtherMoreRecent || setting.isUnset;
      if (isOtherWanted &&
          !otherSetting.isUnset &&
          setting.get() != otherSetting.get()) {
        _modifyKeepingDate(() => setting.set(otherSetting.get()));
      }
    }
  }

  void _mergeSubObjects<T extends KdbxObject>(
    MergeContext mergeContext,
    List<T> me,
    List<T> other, {
    required T Function(T obj) importToHere,
  }) {
    // possibilities:
    // 1. Not changed at all 👍
    // 2. Deleted in other
    // 3. Deleted in this
    // 4. Modified in other
    // 5. Modified in this
    // 6. Moved in other
    // 7. Moved in this

    for (final otherObj in other) {
      final meObj = me.findByUuid(otherObj.uuid);
      if (meObj != null) {
        meObj.merge(mergeContext, otherObj);
        continue;
      }

      // moved or deleted.
      final movedObj = mergeContext.objectIndex[otherObj.uuid];
      if (movedObj != null) {
        _mergeMovedObject(mergeContext, movedObj, otherObj);
        continue;
      }

      _importObject(mergeContext, otherObj, importToHere);
    }
  }

  /// Merges [otherObj] into [movedObj], which lives in another group of this
  /// file, after moving it into this group when the move is the most recent.
  void _mergeMovedObject<T extends KdbxObject>(
    MergeContext mergeContext,
    T movedObj,
    T otherObj,
  ) {
    // SubRosa patch: two groups moved into each other in the two files cannot
    // both be followed. This file keeps its own move, the other file keeps its
    // one: the groups stay where each file put them, and nothing is lost.
    if (_isPlaceToFollow(movedObj, otherObj) && file.canMove(movedObj, this)) {
      // item was moved in the other file, so we have to move it here.
      _followMove(movedObj, otherObj);
      mergeContext.trackChange(movedObj, debug: 'moved to another group');
    }
    // otherwise the item was moved in this file, so nothing to do.

    /* SubRosa patch: a move which is not followed does not give its date to the place
       kept here. The two files would hold the same date for two places, and never agree
       again, even once the groups are no longer moved into each other */
    final placeDate = movedObj.times.locationChanged.get();
    movedObj.merge(mergeContext, otherObj);
    movedObj.times.locationChanged.set(placeDate);
  }

  /// Whether the place of [otherObj], in the other file, wins over the one that
  /// [movedObj] has in this file: the last move does.
  ///
  /// SubRosa patch: upstream could give the same date to two places. An object deleted
  /// on one device and changed later on another one then stayed in the recycle bin of the
  /// first one only. It leaves the recycle bin: emptying it would delete the object on
  /// every device.
  static bool _isPlaceToFollow(KdbxObject movedObj, KdbxObject otherObj) {
    if (movedObj.wasMovedAfter(otherObj)) {
      return false;
    }

    final isOnlyDeletedHere =
        movedObj.isInRecycleBin() && !otherObj.isInRecycleBin();

    return otherObj.wasMovedAfter(movedObj) || isOnlyDeletedHere;
  }

  /// Moves [movedObj] into this group, like the other file did with [otherObj].
  ///
  /// SubRosa patch: the move keeps the date it has in the other file, and does not
  /// count as a change of the content made here. Upstream dated both from the merge:
  /// [movedObj] then looked more recent than [otherObj], whose content was dropped.
  void _followMove(KdbxObject movedObj, KdbxObject otherObj) {
    final contentDate = movedObj.times.lastModificationTime.get();
    file.move(movedObj, this);
    movedObj.times.lastModificationTime.set(contentDate);
    movedObj.times.locationChanged.set(otherObj.times.locationChanged.get());
  }

  /// Imports [otherObj], which this file does not contain, unless this file
  /// permanently deleted it after its last modification.
  ///
  /// When the deletion wins, the object is not imported and the record of
  /// the deletion is kept, so that the other file deletes the object at its
  /// next merge. When the object was created or modified after the deletion,
  /// it is imported and the obsolete record of the deletion is forgotten.
  void _importObject<T extends KdbxObject>(
    MergeContext mergeContext,
    T otherObj,
    T Function(T obj) importToHere,
  ) {
    if (mergeContext.deletionWinsOver(otherObj)) {
      _logger.fine('merge: $otherObj was deleted here, it is not imported.');
      return;
    }

    mergeContext.discardDeletedObject(otherObj.uuid);
    final newMeObject = importToHere(otherObj);
    mergeContext.trackChange(newMeObject, debug: '(was created)');
    newMeObject.merge(mergeContext, otherObj);
  }

  List<KdbxSubNode<dynamic>> get _overwriteNodes => [
    ...objectNodes,
    name,
    notes,
    expanded,
    defaultAutoTypeSequence,
    enableAutoType,
    enableSearching,
    lastTopVisibleEntry,
  ];

  void _overwriteFrom(MergeContext mergeContext, KdbxGroup other) {
    assertSameUuid(other, 'overwrite');
    overwriteSubNodesFrom(mergeContext, _overwriteNodes, other._overwriteNodes);
    // we should probably check that [lastTopVisibleEntry] is still a
    // valid reference?
    times.overwriteFrom(other.times);
  }

  @override
  String toString() {
    return 'KdbxGroup{uuid=$uuid,name=${name.get()}}';
  }
}

extension KdbxGroupInternal on KdbxGroup {
  List<KdbxObject> _siblingsOf(KdbxObject child) {
    return child is KdbxGroup ? _groups : _entries;
  }

  /// Position of [child] among the groups or the entries of this group, -1 when it is
  /// not here. SubRosa patch, for `KdbxUndo`.
  int internalIndexOfChild(KdbxObject child) =>
      _siblingsOf(child).indexOf(child);

  /// Puts [child] back at [index], without dating a change of this group: only used to
  /// take a change back. SubRosa patch, for `KdbxUndo`.
  void internalAttachChild(KdbxObject child, int index) {
    final siblings = _siblingsOf(child);
    siblings.insert(index.clamp(0, siblings.length), child);
  }

  /// Takes [child] out, without dating a change of this group: only used to take a
  /// change back. SubRosa patch, for `KdbxUndo`.
  void internalDetachChild(KdbxObject child) {
    _siblingsOf(child).remove(child);
  }

  void internalRemoveGroup(KdbxGroup group) {
    _modifyKeepingDate(() {
      if (!_groups.remove(group)) {
        throw StateError('Unable to remove $group from $this (Not found)');
      }
    });
  }

  void internalRemoveEntry(KdbxEntry entry) {
    _modifyKeepingDate(() {
      if (!_entries.remove(entry)) {
        throw StateError('Unable to remove $entry from $this (Not found)');
      }
    });
  }
}
