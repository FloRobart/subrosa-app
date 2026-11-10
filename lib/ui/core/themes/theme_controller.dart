import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';
import 'package:subrosa_app/domain/models/themes/theme_selection.dart';
import 'package:subrosa_app/domain/use_cases/themes/theme_usecase.dart';

/// Provides the themes available on the device (bundled and imported).
final availableThemesProvider = FutureProvider<List<ThemeDefinition>>((ref) {
  return ref.read(themeUseCaseProvider).getThemes();
});

/// Provides the theme controller (persisted in the shared preferences).
final themeControllerProvider =
    AsyncNotifierProvider<ThemeController, ThemeSelection>(ThemeController.new);

/// Theme selection in MVVM (state + persistence).
class ThemeController extends AsyncNotifier<ThemeSelection> {
  @override
  Future<ThemeSelection> build() {
    return ref.read(themeUseCaseProvider).getSelection();
  }

  Future<void> setMode(ThemeMode mode) {
    return _update((selection) => selection.copyWith(mode: mode));
  }

  Future<void> setLightTheme(String id) {
    return _update((selection) => selection.copyWith(lightThemeId: id));
  }

  Future<void> setDarkTheme(String id) {
    return _update((selection) => selection.copyWith(darkThemeId: id));
  }

  /// Imports a JSON theme and selects it. Returns null when the user cancelled.
  /// Throws [FormatException] when the file is not a valid theme.
  Future<ThemeDefinition?> importTheme() async {
    final theme = await ref.read(themeUseCaseProvider).importTheme();
    if (theme == null) {
      return null;
    }

    ref.invalidate(availableThemesProvider);
    if (theme.brightness == 'dark') {
      await setDarkTheme(theme.id);
    } else {
      await setLightTheme(theme.id);
    }

    return theme;
  }

  Future<void> deleteImportedTheme(ThemeDefinition theme) async {
    await ref.read(themeUseCaseProvider).deleteImportedTheme(theme.id);
    ref.invalidate(availableThemesProvider);
  }

  Future<void> _update(ThemeSelection Function(ThemeSelection) change) async {
    final current = state.value ?? const ThemeSelection();
    final updated = change(current);
    state = AsyncData(updated);
    await ref.read(themeUseCaseProvider).saveSelection(updated);
  }
}
