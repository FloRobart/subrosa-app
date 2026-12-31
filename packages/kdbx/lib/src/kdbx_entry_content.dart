import 'package:collection/collection.dart' show MapEquality;
import 'package:kdbx/src/crypto/protected_value.dart';
import 'package:kdbx/src/kdbx_binary.dart';
import 'package:kdbx/src/kdbx_entry.dart';

/// What the user put in a version of an entry, without its dates, its place and its
/// history.
///
/// SubRosa patch, see [KdbxEntry.merge].
class KdbxEntryContent {
  const KdbxEntryContent({
    this.strings = const {},
    this.binaries = const {},
    this.properties = const {},
    this.customData = const {},
  });

  final Map<KdbxKey, StringValue> strings;

  /// The attachments. They are compared by identity: the contents to merge or to
  /// compare must share the binaries of the same file.
  final Map<KdbxKey, KdbxBinary> binaries;

  /// Icon, colors, tags, expiry, Auto-Type settings..., by the name of their XML element.
  final Map<String, Object> properties;

  final Map<String, String> customData;

  static const _equality = MapEquality<Object, Object>();

  @override
  bool operator ==(Object other) =>
      other is KdbxEntryContent &&
      _equality.equals(strings, other.strings) &&
      _equality.equals(binaries, other.binaries) &&
      _equality.equals(properties, other.properties) &&
      _equality.equals(customData, other.customData);

  @override
  int get hashCode => Object.hash(
    _equality.hash(strings),
    _equality.hash(binaries),
    _equality.hash(properties),
    _equality.hash(customData),
  );
}
