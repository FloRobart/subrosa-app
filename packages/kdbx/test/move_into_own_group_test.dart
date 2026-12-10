import 'package:kdbx/kdbx.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// A group moved into itself or into a group it holds would be cut from the
/// root group (SubRosa patch): it would vanish with its content at the next save.
void main() {
  final testUtil = TestUtil();

  group('Move of a group into its own content', () {
    test('is refused, and the group stays where it was', () {
      final file = testUtil.createEmptyFile();
      final outer = file.createGroup(
        parent: file.body.rootGroup,
        name: 'outer',
      );
      final inner = file.createGroup(parent: outer, name: 'inner');

      expect(file.canMove(outer, inner), isFalse);
      expect(file.canMove(outer, outer), isFalse);
      expect(() => file.move(outer, inner), throwsStateError);

      expect(outer.parent, file.body.rootGroup);
      expect(file.body.rootGroup.getAllGroups(), containsAll([outer, inner]));
    });

    test('a group still moves into another group, and an entry anywhere', () {
      final file = testUtil.createEmptyFile();
      final first = file.createGroup(
        parent: file.body.rootGroup,
        name: 'first',
      );
      final second = file.createGroup(
        parent: file.body.rootGroup,
        name: 'second',
      );
      final entry = testUtil.createEntry(file, first, 'user', 'secret');

      file.move(first, second);
      file.move(entry, second);

      expect(first.parent, second);
      expect(entry.parent, second);
    });

    test(
      'two groups moved into each other in two files are merged without a loop',
      () async {
        final file = testUtil.createEmptyFile();
        final first = file.createGroup(
          parent: file.body.rootGroup,
          name: 'first',
        );
        final second = file.createGroup(
          parent: file.body.rootGroup,
          name: 'second',
        );
        testUtil.createEntry(file, first, 'user', 'secret');
        final other = await testUtil.saveAndRead(file);

        await Future<void>.delayed(const Duration(milliseconds: 20));
        file.move(first, second);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        final otherFirst = other.findGroupByUuid(first.uuid);
        final otherSecond = other.findGroupByUuid(second.uuid);
        other.move(otherSecond, otherFirst);

        file.merge(other);

        /* Both groups and the entry are still reachable from the root group */
        final groups = file.body.rootGroup.getAllGroups();
        expect(groups, containsAll([first, second]));
        expect(file.body.rootGroup.getAllEntries(), hasLength(1));
        expect(first.parent, second, reason: 'the file keeps its own move');
      },
    );
  });
}
