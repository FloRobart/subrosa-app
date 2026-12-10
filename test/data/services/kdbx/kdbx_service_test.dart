import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/data/models/vault/kdbx_entry_mapper.dart';
import 'package:subrosa_app/data/models/vault/kdbx_keys.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/vault_security_settings.dart';

import '../../../helpers/test_container.dart';

void main() {
  late KdbxService service;
  const masterPassword = 'correct horse battery staple';

  setUp(() {
    service = createTestKdbxService();
  });

  /// A file with one account.
  Future<KdbxFile> createFileWithAccount(VaultSecuritySettings security) async {
    final file = service.create(
      databaseName: 'Test',
      credentials: KdbxService.buildCredentials(masterPassword),
      security: security,
    );
    final entry = KdbxEntry.create(file, file.body.rootGroup);
    file.body.rootGroup.addEntry(entry);
    entry.applyDraft(
      EntryDraft(
        title: 'Gmail',
        username: 'me@gmail.com',
        password: 'secret',
        url: 'https://mail.google.com',
        notes: 'some notes',
        groupUuid: file.body.rootGroup.uuid.uuid,
      ),
    );

    return file;
  }

  group('KdbxService', () {
    for (final kind in KeyDerivationKind.values) {
      test(
        'creates a KeePass 4 file with $kind that reopens with the same password',
        () async {
          final security = fastSecurity.copyWith(
            keyDerivation: kind,
            aesKdfRounds: 10000,
          );
          final file = await createFileWithAccount(security);

          final bytes = await service.save(file);
          final reopened = await service.open(
            bytes,
            KdbxService.buildCredentials(masterPassword),
          );

          final details = reopened.body.rootGroup.entries.single.toDetails();
          expect(details.title, 'Gmail');
          expect(details.password, 'secret');
          expect(reopened.header.version.major, 4);
          expect(service.readSecuritySettings(reopened).keyDerivation, kind);
          expect(
            service.readSecuritySettings(reopened).cipher,
            VaultCipher.aes256,
          );
        },
      );
    }

    test('refuses a wrong password', () async {
      final bytes = await service.save(
        await createFileWithAccount(fastSecurity),
      );

      expect(
        () => service.open(bytes, KdbxService.buildCredentials('wrong')),
        throwsA(isA<KdbxInvalidKeyException>()),
      );
    });

    test(
      'reads the Argon2 parameters and the cipher written in the header',
      () async {
        const security = VaultSecuritySettings(
          keyDerivation: KeyDerivationKind.argon2d,
          memoryMebibytes: 8,
          iterations: 2,
          parallelism: 1,
          cipher: VaultCipher.chaCha20,
        );
        final bytes = await service.save(await createFileWithAccount(security));
        final reopened = await service.open(
          bytes,
          KdbxService.buildCredentials(masterPassword),
        );

        expect(service.readSecuritySettings(reopened), security);
      },
    );

    test(
      'keeps the most recent password when merging two copies of a vault',
      () async {
        final bytes = await service.save(
          await createFileWithAccount(fastSecurity),
        );
        final credentials = KdbxService.buildCredentials(masterPassword);
        final deviceA = await service.open(bytes, credentials);
        final deviceB = await service.open(bytes, credentials);
        final entryA = deviceA.body.rootGroup.entries.single;
        final entryB = deviceB.body.rootGroup.entries.single;

        final base = DateTime.now().toUtc();
        withClock(Clock.fixed(base.add(const Duration(hours: 1))), () {
          entryA.setString(
            KdbxKeys.password,
            ProtectedValue.fromString('changed on A first'),
          );
        });
        withClock(Clock.fixed(base.add(const Duration(hours: 2))), () {
          entryB.setString(
            KdbxKeys.password,
            ProtectedValue.fromString('changed on B later'),
          );
        });
        /* The application saves after every change: the merge happens on saved files */
        await service.save(deviceA);
        await service.save(deviceB);

        service.merge(deviceA, deviceB);

        final merged = deviceA.body.rootGroup.entries.single;
        expect(merged.fieldText(KdbxKeys.password), 'changed on B later');
        expect(
          merged.history.map((version) => version.fieldText(KdbxKeys.password)),
          contains('changed on A first'),
        );
      },
    );

    test(
      'adds the accounts created on the other device when merging',
      () async {
        final bytes = await service.save(
          await createFileWithAccount(fastSecurity),
        );
        final credentials = KdbxService.buildCredentials(masterPassword);
        final deviceA = await service.open(bytes, credentials);
        final deviceB = await service.open(bytes, credentials);

        final newEntry = KdbxEntry.create(deviceB, deviceB.body.rootGroup);
        deviceB.body.rootGroup.addEntry(newEntry);
        newEntry.setString(KdbxKeys.title, PlainValue('Created on B'));

        service.merge(deviceA, deviceB);

        expect(
          deviceA.body.rootGroup.entries.map(
            (entry) => entry.fieldText(KdbxKeys.title),
          ),
          containsAll(['Gmail', 'Created on B']),
        );
      },
    );
  });
}
