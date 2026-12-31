import 'package:flutter_test/flutter_test.dart';
import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/data/models/vault/kdbx_entry_mapper.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';

import '../../../helpers/test_container.dart';

void main() {
  late KdbxFile file;
  late KdbxEntry entry;

  setUp(() {
    file = createTestKdbxService().create(
      databaseName: 'Test',
      credentials: KdbxService.buildCredentials('pw'),
      security: fastSecurity,
    );
    entry = KdbxEntry.create(file, file.body.rootGroup);
    file.body.rootGroup.addEntry(entry);
  });

  EntryDraft draft({List<EntryField> customFields = const []}) {
    return EntryDraft(
      title: '  Bank  ',
      username: 'john',
      password: 'p@ss',
      url: 'https://bank.example.com',
      notes: 'notes',
      customFields: customFields,
      groupUuid: file.body.rootGroup.uuid.uuid,
    );
  }

  group('KdbxEntryMapper', () {
    test('writes the draft, trims the title and protects the password', () {
      entry.applyDraft(draft());

      final details = entry.toDetails();
      expect(details.title, 'Bank');
      expect(details.username, 'john');
      expect(details.password, 'p@ss');
      expect(entry.getString(KdbxKeyCommon.PASSWORD), isA<ProtectedValue>());
    });

    test(
      'keeps a standard field protected when another client protected it',
      () {
        entry.setString(
          KdbxKeyCommon.USER_NAME,
          ProtectedValue.fromString('secret user'),
        );

        entry.applyDraft(draft());

        expect(entry.getString(KdbxKeyCommon.USER_NAME), isA<ProtectedValue>());
        expect(entry.getString(KdbxKeyCommon.TITLE), isA<PlainValue>());
        expect(entry.toDetails().username, 'john');
      },
    );

    test('exposes the expiry date only when the account expires', () {
      entry.applyDraft(draft());
      expect(entry.toSummary().expiresAt, isNull);
      expect(entry.toSummary().isExpired, isFalse);

      entry.times.expires.set(true);
      entry.times.expiryTime.set(DateTime.utc(2020, 1, 1));
      expect(entry.toSummary().expiresAt, DateTime.utc(2020, 1, 1));
      expect(entry.toSummary().isExpired, isTrue);
      expect(entry.toDetails().expiresAt, DateTime.utc(2020, 1, 1));

      entry.times.expiryTime.set(DateTime.utc(2999, 1, 1));
      expect(entry.toSummary().isExpired, isFalse);
    });

    test('adds, protects and removes the custom fields', () {
      entry.applyDraft(
        draft(
          customFields: const [
            EntryField(name: 'PIN', value: '1234', isProtected: true),
            EntryField(name: 'Agency', value: 'Paris', isProtected: false),
          ],
        ),
      );
      expect(entry.toDetails().customFields.length, 2);
      expect(entry.getString(KdbxKey('PIN')), isA<ProtectedValue>());
      expect(entry.getString(KdbxKey('Agency')), isA<PlainValue>());

      entry.applyDraft(
        draft(
          customFields: const [
            EntryField(name: 'PIN', value: '5678', isProtected: true),
          ],
        ),
      );
      final fields = entry.toDetails().customFields;
      expect(fields.single.name, 'PIN');
      expect(fields.single.value, '5678');
    });

    test('tells apart the custom fields that only differ by their case', () {
      const customFields = [
        EntryField(name: 'Code (Carte)', value: '1234', isProtected: true),
        EntryField(name: 'Code (carte)', value: '5678', isProtected: false),
      ];

      entry.applyDraft(draft(customFields: customFields));

      expect(entry.toDetails().customFields, customFields);
    });

    test('keeps a custom field named like a standard one in another case', () {
      const customFields = [
        EntryField(name: 'title', value: 'other title', isProtected: false),
        EntryField(name: 'username', value: 'other user', isProtected: false),
        EntryField(name: 'password', value: 'other p@ss', isProtected: true),
        EntryField(name: 'url', value: 'other url', isProtected: false),
        EntryField(name: 'notes', value: 'other notes', isProtected: false),
      ];

      entry.applyDraft(draft(customFields: customFields));

      final details = entry.toDetails();
      expect(details.customFields, customFields);
      expect(details.title, 'Bank');
      expect(details.username, 'john');
      expect(details.password, 'p@ss');
      expect(details.url, 'https://bank.example.com');
      expect(details.notes, 'notes');
    });

    test('renames a custom field when only its case changes', () {
      const originalField = EntryField(
        name: 'pin',
        value: '1234',
        isProtected: true,
      );
      final renamedField = originalField.copyWith(name: 'PIN');

      entry.applyDraft(draft(customFields: const [originalField]));
      entry.applyDraft(draft(customFields: [renamedField]));

      expect(entry.toDetails().customFields, [renamedField]);
    });

    test('reads the Android package from the URL or the AndroidApp field', () {
      entry.applyDraft(draft());
      expect(entry.toSummary().androidPackage, isNull);

      entry.setString(
        KdbxKeyCommon.URL,
        PlainValue('androidapp://com.example.bank'),
      );
      expect(entry.toSummary().androidPackage, 'com.example.bank');

      entry.setString(
        KdbxKeyCommon.URL,
        PlainValue('https://bank.example.com'),
      );
      entry.setString(KdbxKey('AndroidApp'), PlainValue('com.example.other'));
      expect(entry.toSummary().androidPackage, 'com.example.other');
    });
  });
}
