import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository_local.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_file_info.dart';
import 'package:subrosa_app/utils/vault_file_digest.dart';

void main() {
  const repository = VaultFileRepositoryLocal();
  late Directory directory;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('subrosa_vaults_');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  VaultFileInfo fileNamed(String name) {
    return VaultFileInfo(
      path: path.join(directory.path, name),
      name: name,
      isExternal: true,
    );
  }

  Uint8List bytesOf(int value) => Uint8List.fromList(List.filled(64, value));

  Future<List<String>> namesInDirectory() async {
    return directory
        .list()
        .map((entity) => path.basename(entity.path))
        .toList();
  }

  group('VaultFileRepositoryLocal', () {
    test(
      'keeps the previous version as a backup and leaves no temporary file',
      () async {
        final file = fileNamed('vault.kdbx');

        await repository.writeBytes(file, bytesOf(1));
        await repository.writeBytes(file, bytesOf(2));

        expect(await repository.readBytes(file), bytesOf(2));
        expect(await File('${file.path}.bak').readAsBytes(), bytesOf(1));
        expect(
          await namesInDirectory(),
          unorderedEquals(['vault.kdbx', 'vault.kdbx.bak']),
        );
      },
    );

    test('recognises a file changed by another application', () async {
      final file = fileNamed('vault.kdbx');
      Future<bool> wasChanged(int value) => repository.wasChangedOutsideApp(
        file,
        currentDigest: vaultFileDigest(bytesOf(value)),
      );

      expect(await wasChanged(1), isTrue, reason: 'never written by SubRosa');

      await repository.writeBytes(file, bytesOf(1));
      expect(await wasChanged(1), isFalse);
      expect(await wasChanged(2), isTrue);

      await repository.deleteFile(file);
      expect(await wasChanged(1), isTrue, reason: 'forgotten with the file');
    });

    test('serialises concurrent writes of the same file', () async {
      final file = fileNamed('vault.kdbx');

      await Future.wait([
        for (var value = 1; value <= 10; value++)
          repository.writeBytes(file, bytesOf(value)),
      ]);

      final content = await repository.readBytes(file);
      expect(
        content.every((byte) => byte == content.first),
        isTrue,
        reason: 'one write at a time',
      );
      expect(
        await namesInDirectory(),
        unorderedEquals(['vault.kdbx', 'vault.kdbx.bak']),
      );
    });

    test('restores the backup when the main file disappeared', () async {
      final file = fileNamed('vault.kdbx');
      await repository.writeBytes(file, bytesOf(1));
      await repository.writeBytes(file, bytesOf(2));
      await File(file.path).delete();

      expect(
        await repository.exists(file),
        isTrue,
        reason: 'the backup is enough',
      );
      expect(await repository.readBytes(file), bytesOf(1));
      expect(await File(file.path).exists(), isTrue);
    });

    test('replaces a file which still has the expected digest', () async {
      final file = fileNamed('vault.kdbx');
      await repository.writeBytes(file, bytesOf(1));

      await repository.writeBytes(
        file,
        bytesOf(2),
        expectedDigest: vaultFileDigest(bytesOf(1)),
      );

      expect(await repository.readBytes(file), bytesOf(2));
    });

    test('leaves a file changed by another writer untouched', () async {
      final file = fileNamed('vault.kdbx');
      await repository.writeBytes(file, bytesOf(1));
      await File(file.path).writeAsBytes(bytesOf(7));

      await expectLater(
        repository.writeBytes(
          file,
          bytesOf(2),
          expectedDigest: vaultFileDigest(bytesOf(1)),
        ),
        throwsA(isA<VaultFileChangedException>()),
      );

      expect(await repository.readBytes(file), bytesOf(7));
      expect(await namesInDirectory(), unorderedEquals(['vault.kdbx']));
    });

    test('removes the temporary files left by an interrupted write', () async {
      final file = fileNamed('vault.kdbx');
      final stale = File(
        '${file.path}.deadbeef${Constantes.vaultTemporaryExtension}',
      );
      await stale.writeAsBytes(bytesOf(9));

      await repository.writeBytes(file, bytesOf(1));

      expect(await stale.exists(), isFalse);
    });

    test(
      'writes through a symbolic link instead of replacing it',
      () async {
        final target = File(path.join(directory.path, 'real.kdbx'));
        await target.writeAsBytes(bytesOf(1));
        final link = Link(path.join(directory.path, 'link.kdbx'));
        await link.create('real.kdbx');
        final file = fileNamed('link.kdbx');

        await repository.writeBytes(file, bytesOf(2));

        expect(
          await FileSystemEntity.isLink(link.path),
          isTrue,
          reason: 'the link is kept',
        );
        expect(await target.readAsBytes(), bytesOf(2));
        expect(await File('${target.path}.bak').readAsBytes(), bytesOf(1));
        expect(await repository.readBytes(file), bytesOf(2));
      },
      skip: Platform.isWindows,
    );

    test(
      'makes the written file readable by its owner only',
      () async {
        final file = fileNamed('vault.kdbx');
        await repository.writeBytes(file, bytesOf(1));

        final mode = await File(file.path).stat();
        expect(mode.modeString(), 'rw-------');
      },
      skip: !Platform.isLinux && !Platform.isMacOS,
    );

    test('deletes the file, its backup and its temporary files', () async {
      final file = fileNamed('vault.kdbx');
      await repository.writeBytes(file, bytesOf(1));
      await repository.writeBytes(file, bytesOf(2));
      await File(
        '${file.path}.0000${Constantes.vaultTemporaryExtension}',
      ).writeAsBytes(bytesOf(3));

      await repository.deleteFile(file);

      expect(await namesInDirectory(), isEmpty);
    });
  });
}
