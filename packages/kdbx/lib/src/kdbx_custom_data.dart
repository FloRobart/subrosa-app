import 'package:clock/clock.dart';
import 'package:kdbx/src/internal/extension_utils.dart';
import 'package:kdbx/src/kdbx_format.dart';
import 'package:kdbx/src/kdbx_header.dart';
import 'package:kdbx/src/kdbx_object.dart';
import 'package:kdbx/src/kdbx_xml.dart';
import 'package:xml/xml.dart' as xml;

/// Key/value pairs stored by applications in the meta of a file, or in an
/// entry (kdbx 4).
///
/// SubRosa patch: each item also keeps its `LastModificationTime` (kdbx 4.1),
/// which decides which value wins in a merge. The time is stamped when a value
/// is set, and only written to kdbx 4.1 files like KeePass does.
class KdbxCustomData extends KdbxNode implements KdbxNodeContext {
  KdbxCustomData.create(this.ctx)
    : _data = {},
      _lastModificationTimes = {},
      super.create(TAG_NAME);

  KdbxCustomData.read(super.node, this.ctx)
    : _data = {},
      _lastModificationTimes = {},
      super.read() {
    for (final itemNode in node.findElements(KdbxXml.NODE_CUSTOM_DATA_ITEM)) {
      final key = itemNode.singleTextNode(KdbxXml.NODE_KEY);
      _data[key] = itemNode.singleTextNode(KdbxXml.NODE_VALUE);

      final lastModificationTime = _readLastModificationTime(itemNode);
      if (lastModificationTime != null) {
        _lastModificationTimes[key] = lastModificationTime;
      }
    }
  }

  static const String TAG_NAME = KdbxXml.NODE_CUSTOM_DATA;

  @override
  final KdbxReadWriteContext ctx;

  final Map<String, String> _data;

  /// Last modification time of the items which have one (kdbx 4.1).
  final Map<String, DateTime> _lastModificationTimes;

  Iterable<MapEntry<String, String>> get entries => _data.entries;

  String? operator [](String key) => _data[key];

  /// Stores [value] under [key], stamped with the current time.
  void operator []=(String key, String value) {
    _set(key, value, clock.now().toUtc());
  }

  bool containsKey(String key) => _data.containsKey(key);

  /// When the item [key] was last modified, if the file or this session
  /// recorded it.
  DateTime? lastModificationTimeOf(String key) => _lastModificationTimes[key];

  static DateTime? _readLastModificationTime(xml.XmlElement itemNode) {
    final encoded = itemNode
        .singleElement(KdbxXml.NODE_LAST_MODIFICATION_TIME)
        ?.innerText
        .trim();
    if (encoded == null || encoded.isEmpty) {
      return null;
    }
    return DateTimeUtcNode.decodeDateTime(encoded);
  }

  void _set(String key, String value, DateTime? lastModificationTime) {
    modify(() {
      _data[key] = value;
      if (lastModificationTime == null) {
        _lastModificationTimes.remove(key);
      } else {
        _lastModificationTimes[key] = lastModificationTime;
      }
    });
  }

  @override
  xml.XmlElement toXml() {
    // KeePass only writes the item times to kdbx 4.1 files.
    final writesLastModificationTimes = ctx.header.version >= KdbxVersion.V4_1;

    final el = super.toXml();
    el.children.clear();
    el.children.addAll(
      _data.entries.map((e) {
        final lastModificationTime = _lastModificationTimes[e.key];
        return XmlUtils.createNode(KdbxXml.NODE_CUSTOM_DATA_ITEM, [
          XmlUtils.createTextNode(KdbxXml.NODE_KEY, e.key),
          XmlUtils.createTextNode(KdbxXml.NODE_VALUE, e.value),
          if (writesLastModificationTimes && lastModificationTime != null)
            XmlUtils.createTextNode(
              KdbxXml.NODE_LAST_MODIFICATION_TIME,
              DateTimeUtcNode.encodeDateTime(
                lastModificationTime,
                versionMajor: ctx.versionMajor,
              ),
            ),
        ]);
      }),
    );
    return el;
  }

  /// Merges the items of [other] into this custom data, following KeePass.
  ///
  /// An item dated on both sides is taken from [other] only when its date is
  /// more recent. Otherwise the item of [other] wins when [otherIsNewer]
  /// (its file changed its settings more recently) or when it is missing
  /// here; its date, if any, comes along with it.
  void merge(KdbxCustomData other, bool otherIsNewer) {
    for (final otherEntry in other.entries) {
      final key = otherEntry.key;
      final otherTime = other._lastModificationTimes[key];
      final localTime = _lastModificationTimes[key];

      final bool takeOther;
      if (otherTime != null && localTime != null) {
        takeOther = otherTime.isAfter(localTime);
      } else {
        takeOther = otherIsNewer || !containsKey(key);
      }

      if (takeOther) {
        _set(key, otherEntry.value, otherTime);
      }
    }
  }

  /// Replaces the items with [mergedItems], where a value which is not the one of
  /// this custom data comes from [other], along with its date.
  ///
  /// SubRosa patch, see `KdbxEntry.merge`.
  void applyMergedItems(Map<String, String> mergedItems, KdbxCustomData other) {
    for (final MapEntry(:key, :value) in mergedItems.entries) {
      if (_data[key] != value) {
        _set(key, value, other._lastModificationTimes[key]);
      }
    }
    _data.removeWhere((key, _) => !mergedItems.containsKey(key));
    _lastModificationTimes.removeWhere((key, _) => !_data.containsKey(key));
  }

  void overwriteFrom(KdbxCustomData other) {
    _data.clear();
    _data.addAll(other._data);
    _lastModificationTimes.clear();
    _lastModificationTimes.addAll(other._lastModificationTimes);
  }
}
