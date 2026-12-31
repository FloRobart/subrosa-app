import 'package:kdbx/src/utils/three_way_merge.dart';
import 'package:test/test.dart';

void main() {
  /// Merges two values, null standing for a value which does not exist. Unless told
  /// otherwise, both sides started without any value.
  String? merge({
    List<String?> common = const [null],
    String? older,
    String? recent,
  }) => mergeThreeWays(commonValues: common, older: older, recent: recent);

  group('mergeThreeWays', () {
    test('takes the only change, whichever side made it', () {
      expect(merge(older: 'added'), 'added');
      expect(merge(recent: 'added'), 'added');
      expect(merge(common: ['a'], older: 'b', recent: 'a'), 'b');
      expect(merge(common: ['a'], older: 'a', recent: 'b'), 'b');
      expect(merge(common: ['a'], recent: 'a'), isNull);
      expect(merge(common: ['a'], older: 'a'), isNull);
    });

    test('takes the most recent of two changes', () {
      expect(merge(common: ['a'], older: 'b', recent: 'c'), 'c');
      expect(merge(older: 'b', recent: 'c'), 'c');
    });

    test('keeps a value changed on one side and removed on the other', () {
      expect(merge(common: ['a'], older: 'b'), 'b');
      expect(merge(common: ['a'], recent: 'c'), 'c');
    });

    test('keeps the value when the sides had nothing in common', () {
      expect(merge(common: [], older: 'a'), 'a');
      expect(merge(common: [], recent: 'a'), 'a');
      expect(merge(common: [], older: 'a', recent: 'b'), 'b');
    });

    test('takes a previous value put back on one side', () {
      expect(merge(common: ['a', 'b'], older: 'a', recent: 'b'), 'a');
      expect(merge(common: ['a', 'b'], older: 'b', recent: 'a'), 'a');
    });

    test('never takes an old value for a change', () {
      expect(merge(common: ['a', null], older: 'b', recent: 'a'), 'b');
      expect(merge(common: ['a', null], older: 'a', recent: 'b'), 'b');
    });
  });
}
