import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/repositories/themes/theme_repository.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';
import 'package:subrosa_app/domain/models/themes/theme_selection.dart';

/// Provides an instance of [ThemeUseCase].
final themeUseCaseProvider = Provider<ThemeUseCase>((ref) {
  return ThemeUseCase(
    themeRepository: ref.read(themeRepositoryProvider),
    settingsRepository: ref.read(settingsRepositoryProvider),
  );
});

/// Themes available to the user and the ones they chose.
class ThemeUseCase {
  ThemeUseCase({
    required this.themeRepository,
    required this.settingsRepository,
  });

  final ThemeRepository themeRepository;
  final SettingsRepository settingsRepository;

  Future<List<ThemeDefinition>> getThemes() => themeRepository.getThemes();

  Future<ThemeSelection> getSelection() =>
      settingsRepository.getThemeSelection();

  Future<void> saveSelection(ThemeSelection selection) =>
      settingsRepository.saveThemeSelection(selection);

  /// Imports a JSON theme chosen by the user. Returns null when cancelled.
  /// Throws [FormatException] when the file is not a valid theme.
  Future<ThemeDefinition?> importTheme() => themeRepository.importThemeFile();

  Future<void> deleteImportedTheme(String id) =>
      themeRepository.deleteImportedTheme(id);
}
