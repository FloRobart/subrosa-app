import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository_web.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/utils/vault_file_digest.dart';

Uint8List bytesOf(int value) => Uint8List.fromList(List.filled(64, value));

void main() {
  group('VaultFileRepositoryWeb', () {
    test('keeps its own copy of the content', () async {
      final repository = VaultFileRepositoryWeb();
      final file = await repository.createPrivateFile('Perso.kdbx');
      final written = bytesOf(1);

      await repository.writeBytes(file, written);
      written.fillRange(0, written.length, 9);
      final read = await repository.readBytes(file);
      read.fillRange(0, read.length, 7);

      expect(await repository.readBytes(file), bytesOf(1));
    });

    test('gives two vaults with the same name their own path', () async {
      final repository = VaultFileRepositoryWeb();

      final first = await repository.createPrivateFile('Perso.kdbx');
      final second = await repository.createPrivateFile('Perso.kdbx');

      expect(first.name, second.name);
      expect(first.path, isNot(second.path));
    });

    test('refuses to overwrite a content changed meanwhile', () async {
      final repository = VaultFileRepositoryWeb();
      final file = await repository.createPrivateFile('Perso.kdbx');
      await repository.writeBytes(file, bytesOf(1));
      await repository.writeBytes(file, bytesOf(2));

      await expectLater(
        repository.writeBytes(
          file,
          bytesOf(3),
          expectedDigest: vaultFileDigest(bytesOf(1)),
        ),
        throwsA(isA<VaultFileChangedException>()),
      );
      expect(await repository.readBytes(file), bytesOf(2));
    });

    test('imports the chosen file into the memory of the page', () async {
      final picked = bytesOf(4);
      final repository = VaultFileRepositoryWeb(
        pickFile: () async => (name: 'Import.kdbx', bytes: picked),
      );

      final file = await repository.pickExistingFile();
      picked.fillRange(0, picked.length, 0);

      expect(file!.name, 'Import.kdbx');
      expect(file.isExternal, isFalse);
      expect(await repository.readBytes(file), bytesOf(4));
    });

    test('imports nothing when the user cancels the dialog', () async {
      final repository = VaultFileRepositoryWeb(pickFile: () async => null);

      expect(await repository.pickExistingFile(), isNull);
    });

    test('forgets the content of the forgotten vault', () async {
      final repository = VaultFileRepositoryWeb();
      final file = await repository.createPrivateFile('Perso.kdbx');
      await repository.writeBytes(file, bytesOf(1));
      await repository.setConfiguredFile(file);

      await repository.forgetConfiguredFile(deleteFile: false);

      expect(await repository.getConfiguredFile(), isNull);
      await expectLater(repository.readBytes(file), throwsStateError);
    });

    test('hands the export over to the download of the browser', () async {
      final downloads = <String, Uint8List>{};
      final repository = VaultFileRepositoryWeb(
        downloadFile: (fileName, bytes) {
          downloads[fileName] = bytes;
        },
      );

      final exported = await repository.exportBytes('Perso.kdbx', bytesOf(5));

      expect(exported, isTrue);
      expect(downloads, {'Perso.kdbx': bytesOf(5)});
    });

    test('lists no vault: the page keeps none between two visits', () async {
      expect(await VaultFileRepositoryWeb().listPrivateFiles(), isEmpty);
    });
  });
}
