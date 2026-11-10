import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/utils/vault_file_name.dart';

void main() {
  group('buildDefaultVaultFileName', () {
    test('names the file with the creation date', () {
      final name = buildDefaultVaultFileName(DateTime(2026, 11, 9, 14, 5, 7));

      expect(name, 'subrosa_keepass_2026-11-09_14-05-07.kdbx');
    });
  });

  group('sanitizeVaultFileName', () {
    final now = DateTime(2026, 11, 10, 9, 30, 0);

    test('keeps an ordinary name, accents included', () {
      expect(sanitizeVaultFileName('Coffre privé.kdbx', now: now), 'Coffre privé.kdbx');
      expect(sanitizeVaultFileName('subrosa_keepass_2026-11-09_14-05-07.kdbx', now: now),
          'subrosa_keepass_2026-11-09_14-05-07.kdbx');
    });

    test('keeps only the last segment of a path', () {
      expect(
        sanitizeVaultFileName('../../shared_prefs/FlutterSharedPreferences.xml', now: now),
        'FlutterSharedPreferences.xml.kdbx',
      );
      expect(sanitizeVaultFileName('C:\\Users\\me\\coffre.kdbx', now: now), 'coffre.kdbx');
    });

    test('refuses hidden names and dots only', () {
      expect(sanitizeVaultFileName('..', now: now), 'subrosa_keepass_2026-11-10_09-30-00.kdbx');
      expect(sanitizeVaultFileName('.', now: now), 'subrosa_keepass_2026-11-10_09-30-00.kdbx');
      expect(sanitizeVaultFileName('.hidden.kdbx', now: now), 'hidden.kdbx');
      expect(sanitizeVaultFileName('', now: now), 'subrosa_keepass_2026-11-10_09-30-00.kdbx');
    });

    test('replaces the characters a file system interprets', () {
      expect(sanitizeVaultFileName('a:b*c?"d<e>|f.kdbx', now: now), 'a_b_c__d_e__f.kdbx');
      expect(sanitizeVaultFileName('line\nbreak.kdbx', now: now), 'linebreak.kdbx');
    });

    test('enforces the KeePass extension', () {
      expect(sanitizeVaultFileName('coffre', now: now), 'coffre.kdbx');
      expect(sanitizeVaultFileName('coffre.KDBX', now: now), 'coffre.kdbx');
      expect(sanitizeVaultFileName('coffre.txt', now: now), 'coffre.txt.kdbx');
    });

    test('shortens a very long name', () {
      final longName = '${'a' * 200}.kdbx';

      expect(sanitizeVaultFileName(longName, now: now), '${'a' * 100}.kdbx');
    });
  });
}
