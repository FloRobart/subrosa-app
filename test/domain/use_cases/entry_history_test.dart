import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/models/vault/standard_field_names.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_history.dart';

void main() {
  DateTime onDay(int day) => DateTime.utc(2026, 3, day);

  /// The account as it was saved on [day] of the same month.
  EntryDetails accountOnDay(
    int day, {
    String password = 'secret',
    String notes = '',
    List<EntryField> customFields = const [],
    String groupUuid = 'root',
  }) {
    return EntryDetails(
      uuid: 'account',
      title: 'Banque',
      username: 'me',
      password: password,
      url: '',
      notes: notes,
      customFields: customFields,
      groupUuid: groupUuid,
      groupName: groupUuid,
      createdAt: onDay(1),
      lastModified: onDay(day),
      iconIndex: 0,
    );
  }

  EntryField field(String name, String value, {bool isProtected = false}) =>
      EntryField(name: name, value: value, isProtected: isProtected);

  test('an account never changed has no previous version', () {
    expect(previousVersionsOf([accountOnDay(1)]), isEmpty);
  });

  test('a version shows the old value of what the next one changed', () {
    final firstState = accountOnDay(1, password: 'old', notes: 'same notes');
    final currentState = accountOnDay(5, password: 'new', notes: 'same notes');

    final version = previousVersionsOf([firstState, currentState]).single;

    expect(version.details, firstState);
    expect(version.replacedAt, onDay(5));
    expect(version.replacedFields, [
      field(StandardFieldNames.password, 'old', isProtected: true),
    ]);
    expect(version.addedFieldNames, isEmpty);
  });

  test('a removed field keeps its old value, an added one is only named', () {
    final version = previousVersionsOf([
      accountOnDay(1, customFields: [field('Code PIN', '1234')]),
      accountOnDay(2, customFields: [field('Agence', 'Lyon')]),
    ]).single;

    expect(version.replacedFields, [field('Code PIN', '1234')]);
    expect(version.addedFieldNames, ['Agence']);
  });

  test('an empty field counts as a missing one', () {
    final versions = previousVersionsOf([
      accountOnDay(1),
      accountOnDay(2, notes: 'typed later'),
      accountOnDay(3, customFields: [field('Code PIN', '')]),
      accountOnDay(4),
    ]);

    expect(versions.map((version) => version.details.lastModified), [
      onDay(2),
      onDay(1),
    ]);
    expect(versions.first.replacedFields, [
      field(StandardFieldNames.notes, 'typed later'),
    ]);
    expect(versions.first.addedFieldNames, isEmpty);
    expect(versions.last.replacedFields, isEmpty);
    expect(versions.last.addedFieldNames, [StandardFieldNames.notes]);
  });

  test('two fields whose names only differ by their case are not mixed up', () {
    final version = previousVersionsOf([
      accountOnDay(
        1,
        customFields: [field('Code (Carte)', '1'), field('Code (carte)', '2')],
      ),
      accountOnDay(
        2,
        customFields: [field('Code (Carte)', '1'), field('Code (carte)', '3')],
      ),
    ]).single;

    expect(version.replacedFields, [field('Code (carte)', '2')]);
  });

  test('a field masked in one version is masked in all of them', () {
    final [recentVersion, firstVersion] = previousVersionsOf([
      accountOnDay(1, customFields: [field('Code PIN', '1234')]),
      accountOnDay(
        2,
        customFields: [field('Code PIN', '1234', isProtected: true)],
      ),
      accountOnDay(
        3,
        customFields: [field('Code PIN', '5678', isProtected: true)],
      ),
      accountOnDay(4),
    ]);

    final oldCode = field('Code PIN', '1234', isProtected: true);
    expect(firstVersion.replacedFields, [oldCode]);
    expect(firstVersion.details.customFields, [oldCode]);
    expect(recentVersion.replacedFields.single.isProtected, isTrue);
  });

  test('the versions come with the most recent first', () {
    final versions = previousVersionsOf([
      accountOnDay(1, password: 'first'),
      accountOnDay(2, password: 'second'),
      accountOnDay(3, password: 'third'),
    ]);

    expect(versions.map((version) => version.details.password), [
      'second',
      'first',
    ]);
  });

  group('a version which looks like the previous one', () {
    test('is not shown when the account only moved to another folder', () {
      final versions = previousVersionsOf([
        accountOnDay(1),
        accountOnDay(2, groupUuid: 'folder'),
      ]);

      expect(versions, isEmpty);
    });

    test('is not shown when a field was only masked', () {
      final versions = previousVersionsOf([
        accountOnDay(1, customFields: [field('Code PIN', '1234')]),
        accountOnDay(
          2,
          customFields: [field('Code PIN', '1234', isProtected: true)],
        ),
      ]);

      expect(versions, isEmpty);
    });

    test('leaves the date of the first one', () {
      final version = previousVersionsOf([
        accountOnDay(1, password: 'old'),
        accountOnDay(2, password: 'old', groupUuid: 'folder'),
        accountOnDay(3, password: 'new', groupUuid: 'folder'),
        accountOnDay(4, password: 'new'),
      ]).single;

      expect(version.details.lastModified, onDay(1));
      expect(version.replacedAt, onDay(3));
    });
  });
}
