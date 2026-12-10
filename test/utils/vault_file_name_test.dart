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
      expect(
        sanitizeVaultFileName('Coffre privé.kdbx', now: now),
        'Coffre privé.kdbx',
      );
      expect(
        sanitizeVaultFileName(
          'subrosa_keepass_2026-11-09_14-05-07.kdbx',
          now: now,
        ),
        'subrosa_keepass_2026-11-09_14-05-07.kdbx',
      );
    });

    test('keeps only the last segment of a path', () {
      expect(
        sanitizeVaultFileName(
          '../../shared_prefs/FlutterSharedPreferences.xml',
          now: now,
        ),
        'FlutterSharedPreferences.xml.kdbx',
      );
      expect(
        sanitizeVaultFileName('C:\\Users\\me\\coffre.kdbx', now: now),
        'coffre.kdbx',
      );
    });

    test('refuses hidden names and dots only', () {
      expect(
        sanitizeVaultFileName('..', now: now),
        'subrosa_keepass_2026-11-10_09-30-00.kdbx',
      );
      expect(
        sanitizeVaultFileName('.', now: now),
        'subrosa_keepass_2026-11-10_09-30-00.kdbx',
      );
      expect(sanitizeVaultFileName('.hidden.kdbx', now: now), 'hidden.kdbx');
      expect(
        sanitizeVaultFileName('', now: now),
        'subrosa_keepass_2026-11-10_09-30-00.kdbx',
      );
    });

    test('replaces the characters a file system interprets', () {
      expect(
        sanitizeVaultFileName('a:b*c?"d<e>|f.kdbx', now: now),
        'a_b_c__d_e__f.kdbx',
      );
      expect(
        sanitizeVaultFileName('line\nbreak.kdbx', now: now),
        'linebreak.kdbx',
      );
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

  group('sanitizeVaultFileName follows the rules of the synchronisation server', () {
    final now = DateTime(2026, 11, 10, 9, 30, 0);

    test('keeps the parentheses and the apostrophe', () {
      expect(
        sanitizeVaultFileName("Coffre d'Alice (2).kdbx", now: now),
        "Coffre d'Alice (2).kdbx",
      );
    });

    test('keeps the letters of other scripts and the combining accents', () {
      expect(sanitizeVaultFileName('密码.kdbx', now: now), '密码.kdbx');
      expect(
        sanitizeVaultFileName('Cle\u0301s.kdbx', now: now),
        'Cle\u0301s.kdbx',
      );
    });

    test('replaces the characters that could inject something', () {
      expect(
        sanitizeVaultFileName("'; DROP TABLE vaults; --.kdbx", now: now),
        "'_ DROP TABLE vaults_ --.kdbx",
      );
      expect(sanitizeVaultFileName('<script>.kdbx', now: now), '_script_.kdbx');
      expect(
        sanitizeVaultFileName(r'${x}#[1]%.kdbx', now: now),
        '__x___1__.kdbx',
      );
    });

    test('replaces the invisible and misleading Unicode characters', () {
      expect(sanitizeVaultFileName('\u202Exbdk.kdbx', now: now), '_xbdk.kdbx');
      expect(
        sanitizeVaultFileName('a\u200Bb\u00A0c.kdbx', now: now),
        'a_b_c.kdbx',
      );
      expect(sanitizeVaultFileName('🔑 perso.kdbx', now: now), '_ perso.kdbx');
      expect(sanitizeVaultFileName('a\uD800b.kdbx', now: now), 'a_b.kdbx');
    });

    test('drops the characters that draw nothing, which the server refuses', () {
      /* A Hangul filler, a variation selector and a combining grapheme joiner are letters
         or accents for Unicode: the allow list alone would keep them */
      expect(
        sanitizeVaultFileName('Mon\u3164coffre\uFE0F.kdbx'),
        'Moncoffre.kdbx',
      );
      expect(sanitizeVaultFileName('a\u034Fb.kdbx'), 'ab.kdbx');

      /* A name made of them only has nothing left: it gets a default name */
      final now = DateTime(2026, 11, 26, 10, 30);
      expect(
        sanitizeVaultFileName('\u3164\uFFA0.kdbx', now: now),
        buildDefaultVaultFileName(now),
      );
    });

    test('never starts with a lone accent nor ends with a dot or a space', () {
      expect(
        sanitizeVaultFileName('\u0301coffre.kdbx', now: now),
        'coffre.kdbx',
      );
      expect(sanitizeVaultFileName('coffre. .kdbx', now: now), 'coffre.kdbx');
    });

    test('gives a leading underscore to a name Windows keeps for a device', () {
      expect(sanitizeVaultFileName('CON.kdbx', now: now), '_CON.kdbx');
      expect(
        sanitizeVaultFileName('nul.backup.kdbx', now: now),
        '_nul.backup.kdbx',
      );
      expect(sanitizeVaultFileName('Com1.kdbx', now: now), '_Com1.kdbx');
      expect(sanitizeVaultFileName('console.kdbx', now: now), 'console.kdbx');
    });

    test(
      'never cuts a letter outside the basic plane, nor ends with a dot once shortened',
      () {
        final astralLetter = '\u{1D400}';
        final astralName = '${astralLetter * 150}.kdbx';
        final dottedName = '${'a' * 99}.${'b' * 50}.kdbx';

        expect(
          sanitizeVaultFileName(astralName, now: now),
          '${astralLetter * 100}.kdbx',
        );
        expect(sanitizeVaultFileName(dottedName, now: now), '${'a' * 99}.kdbx');
      },
    );
  });
}
