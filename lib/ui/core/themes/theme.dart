import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';
import 'package:subrosa_app/utils/hex_color.dart';

enum AppFontSize { small, medium, large, xlarge, xxlarge }

/// Builds the Material theme of the application from a [ThemeDefinition].
class AppTheme {
  AppTheme._();

  /// Colour of SubRosa, used when a theme file gives no readable seed.
  static const Color primarySeed = Color(0xFFB23A5E);

  /// Semantic colours, identical in every theme.
  static const Color successColor = Color(0xFF4CAF50);
  static const Color errorColor = Color(0xFFE53935);
  static const Color warningColor = Color(0xFFFF9800);
  static const Color infoColor = Color(0xFF2196F3);

  static const fontSizes = {
    AppFontSize.small: 12.0,
    AppFontSize.medium: 16.0,
    AppFontSize.large: 20.0,
    AppFontSize.xlarge: 24.0,
    AppFontSize.xxlarge: 28.0,
  };

  /// Themes used when the bundled JSON files cannot be read.
  static const ThemeDefinition fallbackLight = ThemeDefinition(
    id: 'subrosa_light',
    name: 'SubRosa clair',
    brightness: 'light',
    colors: ThemeColors(seed: '#B23A5E'),
  );
  static const ThemeDefinition fallbackDark = ThemeDefinition(
    id: 'subrosa_dark',
    name: 'SubRosa sombre',
    brightness: 'dark',
    colors: ThemeColors(seed: '#D9607F'),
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
    final colorScheme = _buildColorScheme(definition, brightness);
    final borderRadius = BorderRadius.circular(definition.shape.borderRadius);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: definition.typography?.fontFamily ?? 'Roboto',

      scaffoldBackgroundColor: colorScheme.surface,

      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        centerTitle: false,
      ),

      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: borderRadius),
        margin: EdgeInsets.zero,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
          elevation: 1,
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          side: BorderSide(color: colorScheme.primary),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colorScheme.primary),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
      ),

      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: borderRadius),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),

      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: borderRadius),
      ),

      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// The colours derived from the seed, then the explicit colours of the theme file.
  static ColorScheme _buildColorScheme(
    ThemeDefinition definition,
    Brightness brightness,
  ) {
    final colors = definition.colors;
    final scheme = ColorScheme.fromSeed(
      seedColor: _parseColor(colors.seed) ?? primarySeed,
      brightness: brightness,
    );

    return scheme.copyWith(
      primary: _parseColor(colors.primary),
      secondary: _parseColor(colors.secondary),
      tertiary: _parseColor(colors.tertiary),
      surface: _parseColor(colors.surface),
      error: _parseColor(colors.error),
    );
  }

  static Color? _parseColor(String? hex) {
    if (hex == null) {
      return null;
    }

    final value = parseHexColorValue(hex);
    if (value == null) {
      return null;
    }

    return Color(value);
  }
}
