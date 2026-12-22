import 'package:clock/clock.dart';
import 'package:kdbx/kdbx.dart';
import 'package:test/test.dart';

import 'internal/test_utils.dart';

/// Changes taken back after a failed write (SubRosa patch).
void main() {
  final testUtil = TestUtil();
  final passwordKey = KdbxKeyCommon.PASSWORD;

  /// A saved file with one entry, so that nothing is dirty.
  Future<(KdbxFile, KdbxEntry)> createSavedFile() async {
    final file = testUtil.createEmptyFile();
    final entry = testUtil.createEntry(
      file,
      file.body.rootGroup,
      'user',
      'first',
    );
    await file.save();

    return (file, entry);
  }

  /// Runs [change] an hour later, so that the dates it writes are different.
  void anHourLater(void Function() change) {
    withClock(
      Clock.fixed(DateTime.now().add(const Duration(hours: 1))),
      change,
    );
  }

  String xmlOf(KdbxObject object) => object.toXml().toXmlString();

  test('an edited entry gets its content, dates and history back', () async {
    final (file, entry) = await createSavedFile();
    final before = xmlOf(entry);

    final undo = KdbxUndo.capture(file, [entry]);
    anHourLater(
      () => entry.setString(passwordKey, ProtectedValue.fromString('second')),
    );
    undo.changeApplied();
    expect(entry.history, hasLength(1));
    undo.undo();

    expect(entry.getString(passwordKey)!.getText(), 'first');
    expect(entry.history, isEmpty);
    expect(xmlOf(entry), before);
    expect(file.isDirty, isFalse);

    /* The next edit keeps the previous version in the history, like any first edit */
    entry.setString(passwordKey, ProtectedValue.fromString('third'));
    expect(entry.history.single.getString(passwordKey)!.getText(), 'first');
  });

  test('a first deletion is undone with the recycle bin it created', () async {
    final (file, entry) = await createSavedFile();
    final root = file.body.rootGroup;
    final before = xmlOf(root);

    final undo = KdbxUndo.capture(file, [entry, root]);
    anHourLater(() => file.deleteEntry(entry));
    undo.changeApplied();
    undo.undo();

    expect(entry.parent, root);
    expect(xmlOf(root), before);
    expect(file.recycleBin, isNull);
    expect(file.body.meta.recycleBinUUID.get()!.isNil, isTrue);
  });

  test('a permanent deletion leaves no record of it', () async {
    final (file, entry) = await createSavedFile();
    final root = file.body.rootGroup;

    final undo = KdbxUndo.capture(file, [entry, root]);
    file.deletePermanently(entry);
    undo.changeApplied();
    undo.undo();

    expect(root.entries, [entry]);
    expect(entry.parent, root);
    expect(file.ctx.deletedObjects, isEmpty);
  });

  test('an object changed again or saved since is left as it is', () async {
    final (file, entry) = await createSavedFile();

    final changedAgain = KdbxUndo.capture(file, [entry]);
    entry.setString(passwordKey, ProtectedValue.fromString('second'));
    changedAgain.changeApplied();
    entry.setString(passwordKey, ProtectedValue.fromString('third'));
    changedAgain.undo();
    expect(entry.getString(passwordKey)!.getText(), 'third');

    final savedSince = KdbxUndo.capture(file, [entry]);
    entry.setString(passwordKey, ProtectedValue.fromString('fourth'));
    savedSince.changeApplied();
    await file.save();
    savedSince.undo();
    expect(entry.getString(passwordKey)!.getText(), 'fourth');
  });
}
