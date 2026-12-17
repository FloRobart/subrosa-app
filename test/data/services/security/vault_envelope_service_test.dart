import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';
import 'package:subrosa_app/data/services/security/vault_envelope_service.dart';
import 'package:subrosa_app/domain/models/vault/vault_security_settings.dart';

import '../../../helpers/test_container.dart';

void main() {
  const password = 'correct horse battery staple';
  late VaultEnvelopeService service;

  /* Bytes that start like a KeePass file, as the vault on the disk does */
  final vaultBytes = Uint8List.fromList([
    0x03,
    0xD9,
    0xA2,
    0x9A,
    0x67,
    0xFB,
    0x4B,
    0xB5,
    ...List.generate(1000, (index) => index % 251),
  ]);

  setUp(() {
    service = createTestEnvelopeService();
  });

  group('VaultEnvelopeService', () {
    test('seals a file that only the same credentials open', () async {
      final key = await service.deriveKey(
        KdbxService.buildCredentials(password),
      );
      final envelope = service.seal(vaultBytes, key, vaultVersion: 1);

      expect(service.open(envelope, key).vaultBytes, vaultBytes);

      final otherKey = await service.deriveKey(
        KdbxService.buildCredentials('another password'),
        salt: service.saltOf(envelope),
      );
      expect(
        () => service.open(envelope, otherKey),
        throwsA(isA<VaultEnvelopeKeyException>()),
      );
    });

    test(
      'hides the file, its header and its exact size from the server',
      () async {
        final key = await service.deriveKey(
          KdbxService.buildCredentials(password),
        );
        final envelope = service.seal(vaultBytes, key, vaultVersion: 1);

        expect(service.isEnvelope(envelope), isTrue);
        expect(service.isEnvelope(vaultBytes), isFalse);
        expect(envelope.sublist(0, 4), VaultEnvelopeService.magicBytes);
        expect(envelope[4], Constantes.envelopeVersion);

        /* The KeePass magic bytes appear nowhere in clear */
        final kdbxMagic = vaultBytes.sublist(0, 8);
        for (var offset = 0; offset + 8 <= envelope.length; offset++) {
          expect(envelope.sublist(offset, offset + 8), isNot(kdbxMagic));
        }

        /* One padding block for a small file: the server only learns a size bucket */
        final overhead =
            VaultEnvelopeService.headerLength + Constantes.envelopeTagLength;
        expect(
          envelope.length,
          Constantes.envelopePaddingBlockBytes + overhead,
        );
        final bigger = service.seal(
          Uint8List(Constantes.envelopePaddingBlockBytes),
          key,
          vaultVersion: 1,
        );
        expect(
          bigger.length,
          2 * Constantes.envelopePaddingBlockBytes + overhead,
        );
      },
    );

    test('never produces the same envelope twice', () async {
      final key = await service.deriveKey(
        KdbxService.buildCredentials(password),
      );

      final first = service.seal(vaultBytes, key, vaultVersion: 1);
      final second = service.seal(vaultBytes, key, vaultVersion: 1);

      expect(first, isNot(second));
      expect(
        service.open(first, key).vaultBytes,
        service.open(second, key).vaultBytes,
      );
    });

    test(
      'refuses an altered envelope and bytes that are not an envelope',
      () async {
        final key = await service.deriveKey(
          KdbxService.buildCredentials(password),
        );
        final envelope = service.seal(vaultBytes, key, vaultVersion: 1);

        /* The salt is part of the authenticated header */
        final alteredHeader = Uint8List.fromList(envelope);
        alteredHeader[6] ^= 0x01;
        expect(
          () => service.open(alteredHeader, key),
          throwsA(isA<VaultEnvelopeKeyException>()),
        );

        final alteredContent = Uint8List.fromList(envelope);
        alteredContent[alteredContent.length - 20] ^= 0x01;
        expect(
          () => service.open(alteredContent, key),
          throwsA(isA<VaultEnvelopeKeyException>()),
        );

        expect(
          () => service.open(vaultBytes, key),
          throwsA(isA<VaultEnvelopeFormatException>()),
        );
        expect(
          () => service.saltOf(Uint8List(3)),
          throwsA(isA<VaultEnvelopeFormatException>()),
        );
        final truncated = envelope.sublist(
          0,
          VaultEnvelopeService.headerLength + 5,
        );
        expect(
          () => service.open(truncated, key),
          throwsA(isA<VaultEnvelopeFormatException>()),
        );
      },
    );

    test('seals the version of the remote vault with the file', () async {
      final key = await service.deriveKey(
        KdbxService.buildCredentials(password),
      );

      final envelope = service.seal(vaultBytes, key, vaultVersion: 12);

      expect(service.open(envelope, key).vaultVersion, 12);
      expect(
        () => service.seal(vaultBytes, key, vaultVersion: 0),
        throwsArgumentError,
      );
    });

    test('refuses an envelope of another version of the format', () async {
      final key = await service.deriveKey(
        KdbxService.buildCredentials(password),
      );
      final envelope = service.seal(vaultBytes, key, vaultVersion: 1);

      /* Version 1 sealed no version of the remote vault: it is not read anymore */
      final previousFormat = Uint8List.fromList(envelope)..[4] = 1;
      final nextFormat = Uint8List.fromList(envelope)
        ..[4] = Constantes.envelopeVersion + 1;

      expect(
        () => service.open(previousFormat, key),
        throwsA(isA<VaultEnvelopeVersionException>()),
      );
      expect(
        () => service.saltOf(nextFormat),
        throwsA(isA<VaultEnvelopeVersionException>()),
      );
    });

    test('derives the same key from the same credentials and salt', () async {
      final credentials = KdbxService.buildCredentials(password);
      final key = await service.deriveKey(credentials);
      final again = await service.deriveKey(credentials, salt: key.salt);

      expect(again.key, key.key);
      expect(again.matches(credentials), isTrue);
      expect(again.matches(KdbxService.buildCredentials('other')), isFalse);
      expect(again.hasSalt(key.salt), isTrue);

      /* Another salt, another key: the salt is what the envelope carries in clear */
      final otherSalt = await service.deriveKey(credentials);
      expect(otherSalt.key, isNot(key.key));
    });

    test('wipes its key material', () async {
      final key = await service.deriveKey(
        KdbxService.buildCredentials(password),
      );

      key.wipe();

      expect(key.key.every((byte) => byte == 0), isTrue);
      expect(key.salt.every((byte) => byte == 0), isTrue);
      expect(key.credentialsHash.every((byte) => byte == 0), isTrue);
    });

    /* A stolen copy of the server must be as hard to attack as a vault with the default
       settings. Once released, the envelope version changes with these parameters */
    test('derives its key with the default key derivation of a vault', () {
      const production = VaultEnvelopeKdfParameters.production;
      const vaultDefaults = VaultSecuritySettings();

      expect(vaultDefaults.keyDerivation, KeyDerivationKind.argon2id);
      expect(production.memoryMebibytes, vaultDefaults.memoryMebibytes);
      expect(production.iterations, vaultDefaults.iterations);
      expect(production.parallelism, vaultDefaults.parallelism);
    });
  });
}
