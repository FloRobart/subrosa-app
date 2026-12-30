import 'package:collection/collection.dart'
    show IterableComparableExtension, IterableExtension;
import 'package:kdbx/src/kdbx_entry_content.dart';
import 'package:kdbx/src/utils/three_way_merge.dart';

/// Reads one value in a version of an entry, null when that version does not have it.
typedef _ValueReader<V> = V? Function(KdbxEntryContent content);

/// The versions of an entry in one file: its history, then the current one.
///
/// SubRosa patch, see `KdbxEntry.merge`.
class KdbxEntryTimeline {
  const KdbxEntryTimeline(this.versions);

  final List<({DateTime date, KdbxEntryContent content})> versions;

  KdbxEntryContent get current => versions.last.content;

  /// Whether the two files had the same content at some point.
  bool sharesVersionWith(KdbxEntryTimeline other) =>
      _valuesSharedWith(other, (content) => content).isNotEmpty;

  /// Puts together what changed in the two files, value by value: see
  /// [mergeThreeWays] for the rules.
  KdbxEntryContent mergeWith(KdbxEntryTimeline other) {
    Map<K, V> merge<K, V extends Object>(
      Map<K, V> Function(KdbxEntryContent content) valuesOf,
    ) {
      final keys = {
        ...valuesOf(current).keys,
        ...valuesOf(other.current).keys,
      };

      return {
        for (final key in keys)
          key: ?_mergeValue(other, (content) => valuesOf(content)[key]),
      };
    }

    return KdbxEntryContent(
      strings: merge((content) => content.strings),
      binaries: merge((content) => content.binaries),
      properties: merge((content) => content.properties),
      customData: merge((content) => content.customData),
    );
  }

  V? _mergeValue<V>(KdbxEntryTimeline other, _ValueReader<V> valueOf) {
    final value = valueOf(current);
    final otherValue = valueOf(other.current);
    final writingDate = _writingDateOf(valueOf);
    final isOlder = other._writingDateOf(valueOf).isAfter(writingDate);

    return mergeThreeWays(
      commonValues: _valuesSharedWith(other, valueOf),
      older: isOlder ? value : otherValue,
      recent: isOlder ? otherValue : value,
    );
  }

  /// When the current value was last written, which may be long before the date of the
  /// current version: changing something else, moving the entry or merging it gives a
  /// new date to the whole entry.
  ///
  /// Once merged, the history mixes the versions of several devices. The ones which hold
  /// a value older than the current one come from a device which had not received it yet:
  /// they do not mean that it was written again after them.
  DateTime _writingDateOf<V>(_ValueReader<V> valueOf) {
    final value = valueOf(current);
    final olderValues = versions
        .map((version) => valueOf(version.content))
        .takeWhile((versionValue) => versionValue != value)
        .toSet();
    final versionsSinceWriting = versions.reversed.takeWhile((version) {
      final versionValue = valueOf(version.content);
      return versionValue == value || olderValues.contains(versionValue);
    });

    return versionsSinceWriting
        .lastWhere((version) => valueOf(version.content) == value)
        .date;
  }

  /// The values that the two files both had, the last one they shared at the end.
  List<V?> _valuesSharedWith<V>(
    KdbxEntryTimeline other,
    _ValueReader<V> valueOf,
  ) {
    final dates = _datesOfEach(valueOf);
    final datesInOther = other._datesOfEach(valueOf);
    final sharedDates = {
      for (final value in dates.keys)
        if (datesInOther.containsKey(value))
          value: _lastSharedDate(dates[value]!, datesInOther[value]!),
    };

    return sharedDates.keys.sortedBy((value) => sharedDates[value]!);
  }

  Map<V?, Set<DateTime>> _datesOfEach<V>(_ValueReader<V> valueOf) {
    final dates = <V?, Set<DateTime>>{};
    for (final (:date, :content) in versions) {
      dates.putIfAbsent(valueOf(content), () => {}).add(date);
    }

    return dates;
  }

  /// When two files last shared a value, from its dates in each of them.
  ///
  /// They may have no date in common: moving an entry dates its content again, and so
  /// did receiving it before this merge. The first of the two last dates is then the
  /// best guess.
  static DateTime _lastSharedDate(
    Set<DateTime> dates,
    Set<DateTime> datesInOther,
  ) {
    final sameDates = dates.intersection(datesInOther);

    return sameDates.maxOrNull ?? [dates.max, datesInOther.max].min;
  }
}
