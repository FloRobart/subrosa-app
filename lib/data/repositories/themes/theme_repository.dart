import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/themes/theme_repository_impl.dart';
import 'package:subrosa_app/data/repositories/themes/theme_repository_local.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';

/// Provides an instance of [ThemeRepository].
final themeRepositoryProvider = Provider<ThemeRepository>((ref) {
  return ThemeRepositoryImpl(local: const ThemeRepositoryLocal());
});

/// Repository interface for the themes: the ones bundled with the application and
/// the ones imported by the user as JSON files.
abstract class ThemeRepository {
  Future<List<ThemeDefinition>> getThemes();

  /// Lets the user choose a JSON file. Returns null when cancelled.
  /// Throws [FormatException] when the file is not a valid theme.
  Future<ThemeDefinition?> importThemeFile();

  Future<void> deleteImportedTheme(String id);
}
