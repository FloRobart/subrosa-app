import 'package:kdbx/src/kdbx_deleted_object.dart';
import 'package:kdbx/src/kdbx_file.dart';
import 'package:kdbx/src/kdbx_group.dart';
import 'package:kdbx/src/kdbx_object.dart';
import 'package:kdbx/src/utils/sequence.dart';
import 'package:xml/xml.dart';

/// Takes back a change of a few objects of a file, for example when the file could
/// not be written: the content, the dates, the history and the place of each object
/// become what they were, as if the change never happened.
///
/// Usage: [KdbxUndo.capture] the objects, change them, call [changeApplied] at once,
/// then [undo] if the change must not be kept.
///
/// Time may pass between [changeApplied] and [undo]. An object changed again in between
/// (another edit, a merge), or saved in between, is left as it is: taking it back would
/// lose more than the change.
///
/// SubRosa patch.
class KdbxUndo {
  /// Remembers the state of [objects]: the ones about to be changed, and the groups
  /// about to receive or lose an object.
  KdbxUndo.capture(this._file, Iterable<KdbxObject> objects)
    : _objects = objects.toSet().map(_CapturedObject.new).toList(),
      _recycleBinUuid = _file.body.meta.recycleBinUUID.get(),
      _deletedObjects = Set.identity()..addAll(_file.ctx.deletedObjects);

  final KdbxFile _file;
  final List<_CapturedObject> _objects;
  final KdbxUuid? _recycleBinUuid;
  final Set<KdbxDeletedObject> _deletedObjects;

  /* What the change did, known once it was applied */
  List<_CreatedObject> _createdObjects = const [];
  List<KdbxDeletedObject> _addedDeletedObjects = const [];
  KdbxUuid? _changedRecycleBinUuid;

  /// Looks at what the change did. Must be called right after it, before anything else
  /// can touch the file.
  void changeApplied() {
    final capturedObjects = _objects.map((captured) => captured.object).toSet();
    _createdObjects = [
      for (final captured in _objects)
        for (final child in captured.addedChildren())
          if (!capturedObjects.contains(child)) _CreatedObject(child),
    ];
    _addedDeletedObjects = _file.ctx.deletedObjects
        .where((deleted) => !_deletedObjects.contains(deleted))
        .toList();
    _changedRecycleBinUuid = _file.body.meta.recycleBinUUID.get();

    for (final captured in _objects) {
      captured.mark = _ChangeMark(captured.object);
    }
  }

  /// Takes the change back.
  void undo() {
    /* Decided before anything is restored: restoring an object touches its parents */
    final restorable = _objects.where((captured) => captured.isUntouched);
    final removable = _createdObjects.where((created) => created.isUntouched);
    final objectsToRestore = restorable.toList();
    final objectsToRemove = removable.toList();

    _forgetAddedDeletions(objectsToRestore);
    for (final captured in objectsToRestore) {
      captured.restore();
    }
    for (final created in objectsToRemove) {
      created.object.parent?.internalDetachChild(created.object);
      _file.dirtyObjects.remove(created.object);
    }
    _restoreRecycleBin();
  }

  /// The objects deleted for good come back: the records of their deletion would
  /// delete them again at the next merge.
  void _forgetAddedDeletions(List<_CapturedObject> objectsToRestore) {
    final bringsBackDeletedObject = objectsToRestore.any(
      (captured) => captured.wasDeleted,
    );
    if (!bringsBackDeletedObject) {
      return;
    }

    _addedDeletedObjects.forEach(_file.ctx.removeDeletedObject);
  }

  /// Names the previous recycle bin again when the change created or deleted one,
  /// unless the recycle bin it created is in use since then.
  void _restoreRecycleBin() {
    final recycleBinUUID = _file.body.meta.recycleBinUUID;
    final changedUuid = _changedRecycleBinUuid;
    final changedSince = recycleBinUUID.get() != changedUuid;
    if (changedUuid == _recycleBinUuid || changedSince) {
      return;
    }

    final createdRecycleBinIsKept = _file.body.rootGroup.getAllGroups().any(
      (group) => group.uuid == changedUuid,
    );
    if (createdRecycleBinIsKept) {
      return;
    }

    recycleBinUUID.set(_recycleBinUuid ?? KdbxUuid.NIL);
    _file.refreshRecycleBin();
  }
}

/// Tells whether an object was changed or saved since the mark was taken.
class _ChangeMark {
  _ChangeMark(this._object)
    : _dirtySince = _object.dirtySince,
      _historyLength = _object.historyLength;

  final KdbxObject _object;
  final TimeSequence? _dirtySince;

  /// A merge may add a revision to the history of an entry without marking it as changed.
  final int _historyLength;

  bool get isStillValid {
    return identical(_object.dirtySince, _dirtySince) &&
        _object.historyLength == _historyLength;
  }
}

/// An object the change added to one of the captured groups.
class _CreatedObject {
  _CreatedObject(this.object) : _mark = _ChangeMark(object);

  final KdbxObject object;
  final _ChangeMark _mark;

  bool get isUntouched => _mark.isStillValid;
}

/// The state of an object before the change.
class _CapturedObject {
  _CapturedObject(this.object)
    : _parent = object.parent,
      _indexInParent = object.parent?.internalIndexOfChild(object) ?? -1,
      _children = _childrenOf(object).toSet(),
      _dirtySince = object.dirtySince,
      _nodeChildren = _copyFields(object.node),
      _timesChildren = _copyFields(object.times.node),
      _restoreContent = object.captureContent();

  final KdbxObject object;
  final KdbxGroup? _parent;
  final int _indexInParent;
  final Set<KdbxObject> _children;
  final TimeSequence? _dirtySince;
  final List<XmlNode> _nodeChildren;
  final List<XmlNode> _timesChildren;
  final void Function() _restoreContent;

  /// Set once the change was applied.
  _ChangeMark? mark;

  bool get isUntouched => mark?.isStillValid ?? false;

  bool get wasDeleted => _parent != null && object.parent == null;

  Iterable<KdbxObject> addedChildren() {
    return _childrenOf(object).where((child) => !_children.contains(child));
  }

  static Iterable<KdbxObject> _childrenOf(KdbxObject object) {
    if (object is! KdbxGroup) {
      return const [];
    }

    return <KdbxObject>[...object.groups, ...object.entries];
  }

  /// The children of [node], with a copy of its fields: a change rewrites the text of
  /// a field in place. The elements holding other elements are never changed.
  static List<XmlNode> _copyFields(XmlElement node) {
    return [
      for (final child in node.children)
        if (child is XmlElement && child.childElements.isEmpty)
          child.copy()
        else
          child,
    ];
  }

  void restore() {
    _restoreChildren(object.node, _nodeChildren);
    _restoreChildren(object.times.node, _timesChildren);
    _restoreContent();
    _restorePlace();

    object.restoreDirtySince(_dirtySince);
    if (_dirtySince == null) {
      object.file.dirtyObjects.remove(object);
    }
  }

  static void _restoreChildren(XmlElement node, List<XmlNode> children) {
    node.children.clear();
    node.children.addAll(children);
  }

  void _restorePlace() {
    final parent = _parent;
    if (parent == null || identical(object.parent, parent)) {
      return;
    }

    object.parent?.internalDetachChild(object);
    parent.internalAttachChild(object, _indexInParent);
    object.restoreParent(parent);
  }
}
