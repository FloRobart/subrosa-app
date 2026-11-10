import 'package:subrosa_app/data/repositories/themes/theme_repository.dart';
import 'package:subrosa_app/data/repositories/themes/theme_repository_local.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';

/// Repository of the themes, read from the assets and the private storage.
class ThemeRepositoryImpl implements ThemeRepository {
  const ThemeRepositoryImpl({required this.local});

  final ThemeRepositoryLocal local;

  /// Bundled themes first, then the imported ones. An imported theme with the id of a
  /// bundled theme replaces it, so that a user can tweak a bundled theme.
  @override
  Future<List<ThemeDefinition>> getThemes() async {
    final bundled = await local.loadBundledThemes();
    final imported = await local.loadImportedThemes();
    final importedIds = imported.map((theme) => theme.id).toSet();

    return [
      ...bundled.where((theme) => !importedIds.contains(theme.id)),
      ...imported,
    ];
  }

  @override
  Future<ThemeDefinition?> importThemeFile() async {
    final content = await local.pickThemeFileContent();
    if (content == null) {
      return null;
    }

    final theme = local.parseTheme(content);
    await local.saveImportedTheme(theme, content);

    return theme;
  }

  @override
  Future<void> deleteImportedTheme(String id) {
    return local.deleteImportedTheme(id);
  }
}
