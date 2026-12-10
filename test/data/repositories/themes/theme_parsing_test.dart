import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/repositories/themes/theme_repository_local.dart';

void main() {
  const local = ThemeRepositoryLocal();

  group('ThemeRepositoryLocal.parseTheme', () {
    test('reads a complete theme file', () {
      final theme = local.parseTheme('''
        {
          "id": "mon_theme", "name": "Mon thème", "brightness": "dark",
          "colors": { "seed": "#7C4DFF", "primary": "#B39DFF" },
          "shape": { "borderRadius": 16 },
          "typography": { "fontFamily": "Roboto" }
        }
      ''');

      expect(theme.id, 'mon_theme');
      expect(theme.brightness, 'dark');
      expect(theme.colors.primary, '#B39DFF');
      expect(theme.shape.borderRadius, 16);
      expect(theme.typography?.fontFamily, 'Roboto');
    });

    test('uses the default shape when the file gives none', () {
      final theme = local.parseTheme(
        '{"id": "a", "name": "A", "brightness": "light", "colors": {"seed": "#112233"}}',
      );

      expect(theme.shape.borderRadius, 12);
      expect(theme.typography, isNull);
    });

    test('refuses an unknown brightness', () {
      expect(
        () => local.parseTheme(
          '{"id": "a", "name": "A", "brightness": "blue", "colors": {"seed": "#112233"}}',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuses a malformed color', () {
      expect(
        () => local.parseTheme(
          '{"id": "a", "name": "A", "brightness": "light", "colors": {"seed": "red"}}',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuses an id with spaces or capitals', () {
      expect(
        () => local.parseTheme(
          '{"id": "My Theme", "name": "A", "brightness": "light", "colors": {"seed": "#112233"}}',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuses a file that is not JSON', () {
      expect(
        () => local.parseTheme('not json'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
