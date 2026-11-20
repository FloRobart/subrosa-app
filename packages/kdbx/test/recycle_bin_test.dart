import 'package:kdbx/kdbx.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// The recycle bin after its permanent deletion (SubRosa patch): the objects
/// deleted afterwards must never leave the file without a trace.
void main() {
  final testUtil = TestUtil();

  group('Recycle bin deleted for good', () {
    test('is forgotten by the file and by its meta', () {
      final file = testUtil.createEmptyFile();
      final entry = testUtil.createEntry(
        file,
        file.body.rootGroup,
        'user',
        'secret',
      );
      file.deleteEntry(entry);
      final recycleBin = file.recycleBin!;

      file.deletePermanently(recycleBin);

      expect(file.recycleBin, isNull);
      expect(file.body.meta.recycleBinUUID.get()!.isNil, isTrue);
    });

    test('a later deletion creates a new recycle bin inside the file', () {
      final file = testUtil.createEmptyFile();
      final first = testUtil.createEntry(
        file,
        file.body.rootGroup,
        'first',
        'secret',
      );
      file.deleteEntry(first);
      final previousRecycleBin = file.recycleBin!;
      file.deletePermanently(previousRecycleBin);

      final second = testUtil.createEntry(
        file,
        file.body.rootGroup,
        'second',
        'secret',
      );
      file.deleteEntry(second);

      final newRecycleBin = file.recycleBin!;
      expect(newRecycleBin.uuid, isNot(previousRecycleBin.uuid));
      expect(second.parent, newRecycleBin);
      expect(file.body.rootGroup.getAllEntries(), contains(second));
      expect(file.body.meta.recycleBinUUID.get(), newRecycleBin.uuid);
    });

    test('deleting a group that holds the recycle bin forgets it too', () {
      final file = testUtil.createEmptyFile();
      final folder = file.createGroup(
        parent: file.body.rootGroup,
        name: 'folder',
      );
      final entry = testUtil.createEntry(file, folder, 'user', 'secret');
      file.deleteEntry(entry);
      final recycleBin = file.recycleBin!;
      file.move(recycleBin, folder);

      file.deletePermanently(folder);

      expect(file.recycleBin, isNull);
      expect(file.body.meta.recycleBinUUID.get()!.isNil, isTrue);
    });
  });
}
