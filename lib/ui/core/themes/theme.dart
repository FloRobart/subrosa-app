import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';
import 'package:subrosa_app/ui/core/themes/app_color_scheme.dart';
import 'package:subrosa_app/ui/core/themes/component_themes.dart';

/// Builds the Material theme of the application from a [ThemeDefinition].
class AppTheme {
  AppTheme._();

  /// Themes used while the bundled JSON files load, and when they cannot be read: the
  /// same colors as these files, so that the first screen does not change color.
  static const ThemeDefinition fallbackLight = ThemeDefinition(
    id: 'subrosa_light',
    name: 'SubRosa clair',
    brightness: 'light',
    colors: ThemeColors(
      seed: '#A51937',
      primary: '#A51937',
      secondary: '#1D4E89',
      tertiary: '#8A5A00',
    ),
  );
  static const ThemeDefinition fallbackDark = ThemeDefinition(
    id: 'subrosa_dark',
    name: 'SubRosa sombre',
    brightness: 'dark',
    colors: ThemeColors(
      seed: '#C82846',
      primary: '#C82846',
      secondary: '#8CB8FF',
      tertiary: '#F2B84B',
    ),
  );

  /// Easier to read than the default sizes of Material: the texts under 16 are a size
  /// larger, the titles of the screens and dialogs stand out in bold, and the letters are
  /// closer to each other.
  static const TextTheme _textTheme = TextTheme(
    headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
    titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(letterSpacing: 0.1),
    titleSmall: TextStyle(fontSize: 15),
    bodyLarge: TextStyle(letterSpacing: 0.1),
    bodyMedium: TextStyle(fontSize: 15, letterSpacing: 0.1),
    bodySmall: TextStyle(fontSize: 13, letterSpacing: 0.1),
    labelLarge: TextStyle(fontSize: 15),
  );

  /// The theme with the given id, or the first theme of the wanted brightness.
  static ThemeDefinition resolve(
    List<ThemeDefinition> themes,
    String id,
    Brightness brightness,
  ) {
    final brightnessName = brightness == Brightness.dark ? 'dark' : 'light';
    final candidates = themes.where(
      (theme) => theme.brightness == brightnessName,
    );

    for (final theme in candidates) {
      if (theme.id == id) {
        return theme;
      }
    }
    if (candidates.isNotEmpty) {
      return candidates.first;
    }

    return brightness == Brightness.dark ? fallbackDark : fallbackLight;
  }

  static ThemeData fromDefinition(ThemeDefinition definition) {
    final brightness = definition.brightness == 'dark'
        ? Brightness.dark
        : Brightness.light;
    final colorScheme = buildAppColorScheme(definition.colors, brightness);
    final components = ComponentThemes(
      colors: colorScheme,
      borderRadius: BorderRadius.circular(definition.shape.borderRadius),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: definition.typography?.fontFamily ?? 'Roboto',
      textTheme: _textTheme,

      /* Surfaces */
      scaffoldBackgroundColor: colorScheme.surface,
      canvasColor: colorScheme.surfaceContainerHigh,
      appBarTheme: components.appBar,
      cardTheme: components.card,
      dialogTheme: components.dialog,
      popupMenuTheme: components.popupMenu,
      snackBarTheme: components.snackBar,

      /* Buttons */
      elevatedButtonTheme: components.elevatedButton,
      filledButtonTheme: components.filledButton,
      outlinedButtonTheme: components.outlinedButton,
      textButtonTheme: components.textButton,
      iconButtonTheme: components.iconButton,
      floatingActionButtonTheme: components.floatingActionButton,

      /* Controls */
      inputDecorationTheme: components.inputDecoration,
      textSelectionTheme: components.textSelection,
      switchTheme: components.switches,
      sliderTheme: components.slider,
      progressIndicatorTheme: components.progressIndicator,
    );
  }
}
