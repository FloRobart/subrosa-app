import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_draft_merge.dart';

void main() {
  const pin = EntryField(name: 'PIN', value: '1234', isProtected: true);
  const fingerprint = EntryField(
    name: 'F-Droid empreinte SHA-256',
    value: '43:23:8D',
    isProtected: false,
  );

  final initial = EntryDetails(
    uuid: 'account-uuid',
    title: 'Site',
    username: 'user',
    password: 'initial password',
    url: 'https://site.example.com',
    notes: 'initial notes',
    customFields: const [pin],
    groupUuid: 'initial-group',
    groupName: 'Initial group',
    createdAt: DateTime.utc(2026),
    lastModified: DateTime.utc(2026),
    iconIndex: 0,
  );

  /// The draft of a form the user did not touch.
  final untouchedDraft = EntryDraft(
    title: initial.title,
    username: initial.username,
    password: initial.password,
    url: initial.url,
    notes: initial.notes,
    customFields: initial.customFields,
    groupUuid: initial.groupUuid,
  );

  test('takes the current values of what the user did not touch', () {
    final current = initial.copyWith(
      title: 'New title',
      username: 'new user',
      password: 'new password',
      url: 'https://new.example.com',
      notes: 'new notes',
      customFields: const [pin, fingerprint],
      groupUuid: 'new-group',
    );

    final merged = untouchedDraft.mergedWith(current, initial: initial);

    expect(
      merged,
      EntryDraft(
        title: current.title,
        username: current.username,
        password: current.password,
        url: current.url,
        notes: current.notes,
        customFields: current.customFields,
        groupUuid: current.groupUuid,
      ),
    );
  });

  test('keeps what the user typed, even over a value changed meanwhile', () {
    final current = initial.copyWith(
      password: 'received password',
      notes: 'received notes',
    );
    final draft = untouchedDraft.copyWith(
      password: 'typed password',
      groupUuid: 'chosen-group',
    );

    final merged = draft.mergedWith(current, initial: initial);

    expect(merged.password, 'typed password');
    expect(merged.groupUuid, 'chosen-group');
    expect(merged.notes, 'received notes');
  });

  test('adds, changes and removes the custom fields the user edited only', () {
    const typedField = EntryField(name: 'New', value: '1', isProtected: false);
    final current = initial.copyWith(customFields: const [pin, fingerprint]);

    final withTypedField = untouchedDraft
        .copyWith(customFields: const [pin, typedField])
        .mergedWith(current, initial: initial);
    final withoutPin = untouchedDraft
        .copyWith(customFields: const [])
        .mergedWith(current, initial: initial);

    expect(withTypedField.customFields, const [pin, typedField, fingerprint]);
    expect(withoutPin.customFields, const [fingerprint]);
  });

  test(
    'forgets a custom field removed meanwhile, unless the user changed it',
    () {
      const changedPin = EntryField(name: 'PIN', value: '9', isProtected: true);
      final current = initial.copyWith(customFields: const []);

      final untouched = untouchedDraft.mergedWith(current, initial: initial);
      final changed = untouchedDraft
          .copyWith(customFields: const [changedPin])
          .mergedWith(current, initial: initial);

      expect(untouched.customFields, isEmpty);
      expect(changed.customFields, const [changedPin]);
    },
  );
}
