import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:collection/collection.dart'
    show IterableExtension, MapEquality, mergeSort;
import 'package:kdbx/src/crypto/protected_value.dart';
import 'package:kdbx/src/internal/extension_utils.dart';
import 'package:kdbx/src/kdbx_binary.dart';
import 'package:kdbx/src/kdbx_consts.dart';
import 'package:kdbx/src/kdbx_custom_data.dart';
import 'package:kdbx/src/kdbx_entry_content.dart';
import 'package:kdbx/src/kdbx_entry_timeline.dart';
import 'package:kdbx/src/kdbx_exceptions.dart';
import 'package:kdbx/src/kdbx_file.dart';
import 'package:kdbx/src/kdbx_format.dart';
import 'package:kdbx/src/kdbx_group.dart';
import 'package:kdbx/src/kdbx_object.dart';
import 'package:kdbx/src/kdbx_xml.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as path;
import 'package:quiver/check.dart';
import 'package:xml/xml.dart';

final _logger = Logger('kdbx.kdbx_entry');

class KdbxKeyCommon {
  static const KEY_TITLE = 'Title';
  static const KEY_URL = 'URL';
  static const KEY_USER_NAME = 'UserName';
  static const KEY_PASSWORD = 'Password';
  static const KEY_OTP = 'OTPAuth';

  static const KdbxKey TITLE = KdbxKey(KEY_TITLE);
  static const KdbxKey URL = KdbxKey(KEY_URL);
  static const KdbxKey USER_NAME = KdbxKey(KEY_USER_NAME);
  static const KdbxKey PASSWORD = KdbxKey(KEY_PASSWORD);
  static const KdbxKey OTP = KdbxKey(KEY_OTP);

  static const List<KdbxKey> all = [
    TITLE,
    URL,
    USER_NAME,
    PASSWORD,
    OTP,
  ];
}

/// Name of a string or of an attachment of an entry.
///
/// The case matters, like in KeePass, KeePassXC and KeePassDX: an entry may
/// hold both `Email` and `email`, or a custom `password` next to the standard
/// `Password`. Upstream ignored the case, so one string replaced the other as
/// soon as the file was read, and it was lost at the next save (SubRosa patch).
class KdbxKey {
  const KdbxKey(this.key);

  final String key;

  @override
  bool operator ==(Object other) => other is KdbxKey && key == other.key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() {
    return 'KdbxKey{key: $key}';
  }
}

extension KdbxEntryInternal on KdbxEntry {
  KdbxEntry cloneInto(KdbxGroup otherGroup, {bool toHistoryEntry = false}) =>
      KdbxEntry.create(
          otherGroup.file,
          otherGroup,
          isHistoryEntry: toHistoryEntry,
        )
        ..forceSetUuid(uuid)
        ..let(toHistoryEntry ? (x) => null : otherGroup.addEntry)
        .._overwriteFrom(
          OverwriteContext.noop,
          this,
          includeHistory: !toHistoryEntry,
        );

  List<KdbxSubNode<dynamic>> get _overwriteNodes => [
    ...objectNodes,
    foregroundColor,
    backgroundColor,
    overrideURL,
    tags,
    ..._carriedNodes,
  ];

  /// What other applications set and SubRosa only carries from one file to another: how
  /// they type the entry in a window, and whether their reports check its password.
  /// SubRosa patch: upstream left it out of the entries it copied.
  List<KdbxSubNode<dynamic>> get _carriedNodes => [
    AutoTypeNode(this),
    StringNode(this, 'QualityCheck'),
  ];

  void _overwriteFrom(
    OverwriteContext overwriteContext,
    KdbxEntry other, {
    bool includeHistory = false,
  }) {
    // we only support overwriting history, if it is empty.
    checkArgument(
      !includeHistory || history.isEmpty,
      message: 'We can only overwrite with history, if local history is empty.',
    );
    assertSameUuid(other, 'overwrite');
    overwriteSubNodesFrom(
      overwriteContext,
      _overwriteNodes,
      other._overwriteNodes,
    );
    // overwrite all strings
    final stringsDiff = _diffMap(_strings, other._strings);
    if (stringsDiff.isNotEmpty) {
      overwriteContext.trackChange(
        this,
        node: 'strings',
        debug: 'changed: ${stringsDiff.join(',')}',
      );
    }
    _strings.clear();
    _strings.addAll(other._strings);
    // overwrite all binaries
    final newBinaries = _ownBinariesOf(other);
    _binaries.clear();
    _binaries.addAll(newBinaries);
    customData.overwriteFrom(other.customData);
    times.overwriteFrom(other.times);
    if (includeHistory) {
      for (final historyEntry in other.history) {
        // A history revision is cloned as a history entry: it must not be
        // added to the group as a second entry with the same uuid.
        history.add(historyEntry.cloneInto(parent!, toHistoryEntry: true));
      }
    }
  }

  /// The attachments of [version], with the binaries of this file.
  Map<KdbxKey, KdbxBinary> _ownBinariesOf(KdbxEntry version) {
    return version._binaries.map(
      (key, value) => MapEntry(
        key,
        ctx.findBinaryByValue(value) ??
            (value..let((that) => ctx.addBinary(that))),
      ),
    );
  }

  List<String> _diffMap(Map<Object, Object?> a, Map<Object, Object?> b) {
    final keys = {...a.keys, ...b.keys};
    final ret = <String>[];
    for (final key in keys) {
      if (a[key] != b[key]) {
        ret.add(key.toString());
      }
    }
    return ret;
  }
}

class KdbxEntry extends KdbxObject {
  /// Creates a new entry in the given parent group.
  /// callers are still responsible for calling [parent.addEntry(..)]!
  ///
  /// FIXME: this makes no sense, we should automatically attach this to the parent.
  KdbxEntry.create(
    KdbxFile file,
    KdbxGroup parent, {
    this.isHistoryEntry = false,
  }) : history = [],
       customData = KdbxCustomData.create(file.ctx),
       super.create(file.ctx, file, 'Entry', parent) {
    icon.set(KdbxIcon.Key);
  }

  KdbxEntry.read(
    KdbxReadWriteContext ctx,
    KdbxGroup? parent,
    XmlElement node, {
    this.isHistoryEntry = false,
  }) : history = [],
       customData =
           node
               .singleElement(KdbxXml.NODE_CUSTOM_DATA)
               ?.let((e) => KdbxCustomData.read(e, ctx)) ??
           KdbxCustomData.create(ctx),
       super.read(ctx, parent, node) {
    _strings.addEntries(
      node.findElements(KdbxXml.NODE_STRING).map((el) {
        final key = KdbxKey(el.findElements(KdbxXml.NODE_KEY).single.text);
        final valueNode = el.findElements(KdbxXml.NODE_VALUE).single;
        if (valueNode.getAttribute(KdbxXml.ATTR_PROTECTED)?.toLowerCase() ==
            'true') {
          return MapEntry(key, KdbxFile.protectedValueForNode(valueNode));
        } else {
          return MapEntry(key, PlainValue(valueNode.text));
        }
      }),
    );
    _binaries.addEntries(
      node.findElements(KdbxXml.NODE_BINARY).map((el) {
        final key = KdbxKey(el.findElements(KdbxXml.NODE_KEY).single.text);
        final valueNode = el.findElements(KdbxXml.NODE_VALUE).single;
        final ref = valueNode.getAttribute(KdbxXml.ATTR_REF);
        if (ref != null) {
          final refId = int.parse(ref);
          final binary = ctx.binaryById(refId);
          if (binary == null) {
            throw KdbxCorruptedFileException(
              'Unable to find binary with id $refId',
            );
          }
          return MapEntry(key, binary);
        }

        return MapEntry(
          key,
          KdbxBinary.readBinaryXml(valueNode, isInline: true),
        );
      }),
    );
    history.addAll(
      node
              .findElements(KdbxXml.NODE_HISTORY)
              .singleOrNull
              ?.findElements('Entry')
              .map(
                (entry) =>
                    KdbxEntry.read(ctx, parent, entry, isHistoryEntry: true),
              )
              .toList() ??
          [],
    );
  }

  final bool isHistoryEntry;

  final List<KdbxEntry> history;

  ColorNode get foregroundColor => ColorNode(this, 'ForegroundColor');
  ColorNode get backgroundColor => ColorNode(this, 'BackgroundColor');
  StringNode get overrideURL => StringNode(this, 'OverrideURL');
  StringNode get tags => StringNode(this, 'Tags');

  final KdbxCustomData customData;

  @override
  set file(KdbxFile file) {
    super.file = file;
    // TODO this looks like some weird workaround, get rid of the
    // `file` reference.
    for (final historyEntry in history) {
      historyEntry.file = file;
    }
  }

  @override
  void onBeforeModify() {
    super.onBeforeModify();
    history.add(_toHistoryEntry());
    applyHistoryLimits();
  }

  KdbxEntry _toHistoryEntry() {
    return KdbxEntry.read(ctx, parent, toXml(), isHistoryEntry: true)
      ..file = file;
  }

  /// Drops the oldest history entries which exceed the `HistoryMaxItems` and
  /// `HistoryMaxSize` limits of the file, like KeePass does after every
  /// modification (`PwEntry.MaintainBackups`).
  ///
  /// A negative limit means unlimited. A limit missing from the file is not
  /// applied either: this package never deletes history that the file did
  /// not ask to bound. The size of a history entry is estimated by
  /// [sizeEstimate].
  ///
  /// SubRosa patch: upstream stored the limits but never applied them, so the
  /// history of an entry grew without bounds.
  void applyHistoryLimits() {
    if (isHistoryEntry || history.isEmpty) {
      return;
    }
    final meta = file.body.meta;

    final maxItems = meta.historyMaxItems.get();
    if (maxItems != null && maxItems >= 0) {
      while (history.length > maxItems) {
        _removeOldestHistoryEntry();
      }
    }

    final maxSize = meta.historyMaxSize.get();
    if (maxSize != null && maxSize >= 0) {
      while (history.isNotEmpty && _historySizeEstimate() > maxSize) {
        _removeOldestHistoryEntry();
      }
    }
  }

  /// Rough size of this entry in bytes, as counted by the history size limit:
  /// the UTF-8 length of the keys and values of the strings, plus the length
  /// of the binaries.
  int get sizeEstimate {
    var size = 0;
    for (final stringEntry in _strings.entries) {
      size += utf8.encode(stringEntry.key.key).length;
      size += utf8.encode(stringEntry.value?.getText() ?? '').length;
    }
    for (final binary in _binaries.values) {
      size += binary.value.length;
    }
    return size;
  }

  int _historySizeEstimate() {
    var size = 0;
    for (final historyEntry in history) {
      size += historyEntry.sizeEstimate;
    }
    return size;
  }

  /// Removes the history entry with the oldest modification time; the first
  /// one in the list when several share it.
  void _removeOldestHistoryEntry() {
    var oldestIndex = 0;
    var oldestTime = history[0]._modificationTime;
    for (var index = 1; index < history.length; index++) {
      final time = history[index]._modificationTime;
      if (time.isBefore(oldestTime)) {
        oldestIndex = index;
        oldestTime = time;
      }
    }
    history.removeAt(oldestIndex);
  }

  DateTime get _modificationTime =>
      times.lastModificationTime.get() ?? DateTimeUtcNode.minDate;

  @override
  XmlElement toXml() {
    final el = super.toXml()..replaceSingle(customData.toXml());
    XmlUtils.removeChildrenByName(el, KdbxXml.NODE_STRING);
    XmlUtils.removeChildrenByName(el, KdbxXml.NODE_HISTORY);
    XmlUtils.removeChildrenByName(el, KdbxXml.NODE_BINARY);
    el.children.addAll(
      stringEntries.map((stringEntry) {
        final value = XmlElement(XmlName(KdbxXml.NODE_VALUE));
        if (stringEntry.value is ProtectedValue) {
          value.attributes.add(
            XmlAttribute(XmlName(KdbxXml.ATTR_PROTECTED), KdbxXml.VALUE_TRUE),
          );
          KdbxFile.setProtectedValueForNode(
            value,
            stringEntry.value as ProtectedValue?,
          );
        } else if (stringEntry.value is StringValue) {
          value.children.add(XmlText(stringEntry.value!.getText()!));
        }
        return XmlElement(XmlName(KdbxXml.NODE_STRING))
          ..children.addAll([
            XmlElement(XmlName(KdbxXml.NODE_KEY))
              ..children.add(XmlText(stringEntry.key.key)),
            value,
          ]);
      }),
    );
    el.children.addAll(
      binaryEntries.map((binaryEntry) {
        final key = binaryEntry.key;
        final binary = binaryEntry.value;
        final value = XmlElement(XmlName(KdbxXml.NODE_VALUE));
        if (binary.isInline) {
          binary.saveToXml(value);
        } else {
          final binaryIndex = ctx.findBinaryId(binary);
          value.addAttribute(KdbxXml.ATTR_REF, binaryIndex.toString());
        }
        return XmlElement(XmlName(KdbxXml.NODE_BINARY))
          ..children.addAll([
            XmlElement(XmlName(KdbxXml.NODE_KEY))
              ..children.add(XmlText(key.key)),
            value,
          ]);
      }),
    );
    if (!isHistoryEntry) {
      el.children.add(
        XmlElement(XmlName(KdbxXml.NODE_HISTORY))
          ..children.addAll(history.map((e) => e.toXml())),
      );
    }
    return el;
  }

  final Map<KdbxKey, StringValue?> _strings = {};

  final Map<KdbxKey, KdbxBinary> _binaries = {};

  Iterable<MapEntry<KdbxKey, KdbxBinary>> get binaryEntries =>
      _binaries.entries;

  KdbxBinary? getBinary(KdbxKey key) => _binaries[key];

  //  Map<KdbxKey, StringValue> get strings => UnmodifiableMapView(_strings);

  Iterable<MapEntry<KdbxKey, StringValue?>> get stringEntries =>
      _strings.entries;

  StringValue? getString(KdbxKey key) => _strings[key];

  void setString(KdbxKey key, StringValue? value) {
    if (_strings[key] == value) {
      _logger.finest('Value did not change for $key');
      return;
    }
    modify(() {
      if (value == null) {
        _strings.remove(key);
      } else {
        _strings[key] = value;
      }
    });
  }

  void renameKey(KdbxKey oldKey, KdbxKey newKey) {
    final value = _strings[oldKey];
    removeString(oldKey);
    _strings[newKey] = value;
  }

  void removeString(KdbxKey key) => setString(key, null);

  String? _plainValue(KdbxKey key) {
    final value = _strings[key];
    if (value is PlainValue) {
      return value.getText();
    }
    return value?.toString();
  }

  String? get label =>
      _plainValue(KdbxKeyCommon.TITLE)?.takeUnlessBlank() ??
      _plainValue(KdbxKeyCommon.URL)?.takeUnlessBlank();

  set label(String? label) => setString(KdbxKeyCommon.TITLE, PlainValue(label));

  /// Creates a new binary and adds it to this entry.
  KdbxBinary createBinary({
    required bool isProtected,
    required String name,
    required Uint8List bytes,
  }) {
    // make sure we don't have a path, just the file name.
    final key = _uniqueBinaryName(path.basename(name));
    final binary = KdbxBinary(
      isInline: false,
      isProtected: isProtected,
      value: bytes,
    );
    modify(() {
      file.ctx.addBinary(binary);
      _binaries[key] = binary;
    });
    return binary;
  }

  void removeBinary(KdbxKey binaryKey) {
    modify(() {
      final binary = _binaries.remove(binaryKey);
      if (binary == null) {
        throw StateError(
          'Trying to remove binary key $binaryKey does not exist.',
        );
      }
      // binary will not be removed (yet) from file, because it will
      // be referenced in history.
    });
  }

  KdbxKey _uniqueBinaryName(String fileName) {
    final lastIndex = fileName.lastIndexOf('.');
    final baseName = lastIndex > -1
        ? fileName.substring(0, lastIndex)
        : fileName;
    final ext = lastIndex > -1 ? fileName.substring(lastIndex + 1) : 'ext';
    for (var i = 0; i < 1000; i++) {
      final k = i == 0 ? KdbxKey(fileName) : KdbxKey('$baseName$i.$ext');
      if (!_binaries.containsKey(k)) {
        return k;
      }
    }
    throw StateError('Unable to find unique name for $fileName');
  }

  /// Merges the version of another file into this entry.
  ///
  /// When one of the two versions was made from the other one, it replaces it. When
  /// both files changed the entry since their last common version, the changes of
  /// both are kept, see [_mergeChangesOf]. The history receives every version of the
  /// two files, within its limits.
  ///
  /// SubRosa patch: upstream kept the version with the latest date as a whole. The
  /// values that only the other one held were left in the history.
  @override
  void merge(MergeContext mergeContext, KdbxEntry other) {
    assertSameUuid(other, 'merge');
    final lastMove = times.lastMoveWith(other.times);
    final carriedSettings = _mergeCarriedSettingsOf(other);

    if (_hasVersion(other)) {
      _logger.finest('$this has no incoming changes.');
    } else if (other._hasVersion(this)) {
      _logger.finest('$this has incoming changes.');
      _replaceWith(mergeContext, other);
    } else {
      _logger.finest('$this was changed in both files.');
      _mergeChangesOf(mergeContext, other);
    }

    /* The groups are merged apart from the content: whichever version was kept, the
       entry is where the last move put it */
    times.locationChanged.set(lastMove);
    _writeCarriedSettings(mergeContext, carriedSettings);
    _mergeHistoryOf(mergeContext, other);
    // the imported revisions count against the limits of this file.
    applyHistoryLimits();
    mergeContext.markAsMerged(this);
  }

  /// Whether [version], found in another file, is the current version of this entry
  /// or one of its history.
  bool _hasVersion(KdbxEntry version) =>
      [this, ...history].any((known) => known._isSameVersionAs(version));

  /// Whether two files hold the same version of an entry. The date is not enough to
  /// tell: it has a precision of one second.
  ///
  /// Only the texts and the attachments are compared. When it saves a file, another
  /// application may write an empty value, a protection or an icon in its own way,
  /// without changing the entry.
  bool _isSameVersionAs(KdbxEntry other) {
    return _modificationTime == other._modificationTime &&
        const MapEquality<KdbxKey, String>().equals(_texts, other._texts) &&
        _hasSameBinariesAs(other);
  }

  /// The strings which are not empty.
  Map<KdbxKey, String> get _texts => {
    for (final MapEntry(:key, :value) in _strings.entries)
      if (value?.getText() case final text? when text.isNotEmpty) key: text,
  };

  bool _hasSameBinariesAs(KdbxEntry other) {
    return _binaries.length == other._binaries.length &&
        _binaries.entries.every(
          (attachment) =>
              other._binaries[attachment.key]?.valueEqual(attachment.value) ??
              false,
        );
  }

  /// Takes [version], from the other file, as it is and with its dates. Dated from
  /// the merge, it would win over a change made in the other file in between.
  void _replaceWith(MergeContext mergeContext, KdbxEntry version) {
    modify(() => _overwriteFrom(mergeContext, version));
    times.overwriteFrom(version.times);
  }

  /// Merges the version of a file which changed this entry too: what changed in one file
  /// only is kept, and the last change wins for a value which changed in both.
  void _mergeChangesOf(MergeContext mergeContext, KdbxEntry other) {
    final timeline = _timelineOf(this, _contentOf);
    final otherTimeline = _timelineOf(other, _contentOf);
    final isSameVersionDatedAgain =
        timeline.current == otherTimeline.current &&
        !history.any((version) => version.wasModifiedAfter(other));
    if (isSameVersionDatedAgain) {
      /* Even an older date: the next merges must recognise the version of the other
         file as a common one */
      times.overwriteFrom(other.times);
      return;
    }
    final comesFromThisVersion =
        !mergeContext.hasOwnChanges &&
        other.wasModifiedAfter(this) &&
        !timeline.sharesVersionWith(otherTimeline);
    if (comesFromThisVersion) {
      /* The history of the other version is too short to show it */
      _replaceWith(mergeContext, other);
      return;
    }

    final localVersion = _toHistoryEntry();
    final merged = timeline.mergeWith(otherTimeline);
    final hasEveryChange =
        wasModifiedAfter(other) && merged == timeline.current;
    final otherHasEveryChange =
        other.wasModifiedAfter(this) && merged == otherTimeline.current;

    if (otherHasEveryChange) {
      _replaceWith(mergeContext, other);
    } else if (!hasEveryChange) {
      _writeMergedVersion(mergeContext, merged, other);
    }

    history
      ..add(localVersion)
      ..add(other.cloneInto(parent!, toHistoryEntry: true));
  }

  /// What to keep of the settings of [_carriedNodes] in the two files.
  ///
  /// They are merged on their own, even when one file has every change of the other
  /// one. Until patch 20, a device left them out of the entries it received: the most
  /// recent version may lack settings that nobody removed, and which would then be lost
  /// on the last device which has them.
  Map<String, Object> _mergeCarriedSettingsOf(KdbxEntry other) {
    final settings = _valuesOf(_carriedNodes);
    final otherSettings = _valuesOf(other._carriedNodes);
    if (_haveSameValues(settings, otherSettings)) {
      return settings;
    }

    KdbxEntryContent settingsOf(KdbxEntry version) =>
        KdbxEntryContent(properties: _valuesOf(version._carriedNodes));

    return _timelineOf(
      this,
      settingsOf,
    ).mergeWith(_timelineOf(other, settingsOf)).properties;
  }

  /// Writes [settings] in the current version. This does not make another version: the
  /// entry keeps its date, and its history does not receive a copy.
  void _writeCarriedSettings(
    MergeContext mergeContext,
    Map<String, Object> settings,
  ) {
    if (_haveSameValues(settings, _valuesOf(_carriedNodes))) {
      return;
    }
    final modificationTime = times.lastModificationTime.get();
    final previousVersions = List.of(history);

    modify(() => _writeValues(_carriedNodes, settings));
    history
      ..clear()
      ..addAll(previousVersions);
    times.lastModificationTime.set(modificationTime);
    mergeContext.trackChange(this, debug: 'settings of other applications');
  }

  /// The versions of [entry], which may come from another file, read with [contentOf].
  KdbxEntryTimeline _timelineOf(
    KdbxEntry entry,
    KdbxEntryContent Function(KdbxEntry version) contentOf,
  ) {
    return KdbxEntryTimeline([
      for (final version in [...entry.history, entry])
        (date: version._modificationTime, content: contentOf(version)),
    ]);
  }

  /// The content of [version], which may come from another file, with the binaries of
  /// this file.
  KdbxEntryContent _contentOf(KdbxEntry version) {
    return KdbxEntryContent(
      strings: {
        for (final MapEntry(:key, :value) in version._strings.entries)
          key: ?value,
      },
      binaries: _ownBinariesOf(version),
      properties: _valuesOf(version._properties),
      customData: Map.fromEntries(version.customData.entries),
    );
  }

  /// What the user sets besides the strings and the attachments.
  List<KdbxSubNode<dynamic>> get _properties => [
    ..._overwriteNodes,
    times.expires,
    times.expiryTime,
  ];

  /// The values of [nodes] by name, without the ones which were never set.
  static Map<String, Object> _valuesOf(List<KdbxSubNode<dynamic>> nodes) => {
    for (final node in nodes)
      if (!node.isUnset) node.name: node.get() as Object,
  };

  static bool _haveSameValues(
    Map<String, Object> values,
    Map<String, Object> otherValues,
  ) => const MapEquality<String, Object>().equals(values, otherValues);

  /// Writes [values] in [nodes], and removes the ones which are not in it.
  static void _writeValues(
    List<KdbxSubNode<dynamic>> nodes,
    Map<String, Object> values,
  ) {
    for (final node in nodes) {
      final value = values[node.name];
      if (value != null) {
        node.set(value);
      } else if (!node.isUnset) {
        node.remove();
      }
    }
  }

  /// Writes a version which exists in none of the two files.
  ///
  /// It is dated just after both: every application sees it as the most recent one.
  /// Dated from the merge, it would win over a change that the user really made in
  /// between on another device.
  void _writeMergedVersion(
    MergeContext mergeContext,
    KdbxEntryContent content,
    KdbxEntry other,
  ) {
    final lastChange = wasModifiedAfter(other)
        ? _modificationTime
        : other._modificationTime;

    modify(() => _overwriteContent(content, other));
    times.lastModificationTime.set(lastChange.add(const Duration(seconds: 1)));
    mergeContext.trackChange(this, debug: 'changes of both files merged');
  }

  /// Replaces the values with [content], merged from this entry and from [other].
  void _overwriteContent(KdbxEntryContent content, KdbxEntry other) {
    _strings
      ..clear()
      ..addAll(content.strings);
    _binaries
      ..clear()
      ..addAll(content.binaries);
    customData.applyMergedItems(content.customData, other.customData);
    _writeValues(_properties, content.properties);
  }

  /// Adds the versions which only the history of [other] holds. The history then
  /// holds each version once, without the current one, the oldest first.
  void _mergeHistoryOf(MergeContext mergeContext, KdbxEntry other) {
    final knownVersions = HashSet<KdbxEntry>(
      equals: (first, second) => first._isSameVersionAs(second),
      hashCode: (version) => version._modificationTime.hashCode,
    )..add(this);
    history.retainWhere(knownVersions.add);

    for (final version in other.history) {
      if (!knownVersions.add(version)) {
        continue;
      }
      mergeContext.trackChange(
        this,
        debug: 'merge in history ${version._modificationTime}',
      );
      history.add(version.cloneInto(parent!, toHistoryEntry: true));
    }

    final modificationTimes = {
      for (final version in history) version: version._modificationTime,
    };
    mergeSort(
      history,
      compare: (first, second) =>
          modificationTimes[first]!.compareTo(modificationTimes[second]!),
    );
  }

  @override
  void Function() captureContent() {
    final strings = Map.of(_strings);
    final binaries = Map.of(_binaries);
    final previousVersions = List.of(history);

    return () {
      _strings
        ..clear()
        ..addAll(strings);
      _binaries
        ..clear()
        ..addAll(binaries);
      history
        ..clear()
        ..addAll(previousVersions);
    };
  }

  @override
  int get historyLength => history.length;

  String? debugLabel() => label ?? _plainValue(KdbxKeyCommon.USER_NAME);

  @override
  String toString() {
    return 'KdbxEntry{uuid=$uuid,'
        'name=${debugLabel()}}';
  }
}
