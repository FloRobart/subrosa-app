import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';
import 'package:subrosa_app/ui/core/themes/neutral_colors.dart';
import 'package:subrosa_app/utils/color_contrast.dart';
import 'package:subrosa_app/utils/hex_color.dart';

/// Crimson of SubRosa, used when a theme file gives no readable seed.
const Color _fallbackSeed = Color(0xFFC82846);

/* Used by the themes whose file gives none */
const Color _darkBackground = Color(0xFF0B0B0D);
const Color _lightBackground = Color(0xFFF3F3F5);
const Color _darkError = Color(0xFFFF8A7A);
const Color _lightError = Color(0xFFC4320A);

/// Builds the colors of the application: the accents of a theme file over neutral greys.
///
/// Each accent has one meaning, so that a color always says the same thing:
/// - `primary`: the main action of a screen;
/// - `secondary`: everything else that can be acted on (links, switches, focused field,
///   buttons of a dialog), and the icons that tell the sections of a screen apart;
/// - `tertiary`: the folders;
/// - `error`: the errors and the deletions.
ColorScheme buildAppColorScheme(ThemeColors colors, Brightness brightness) {
  final neutrals = _neutralsOf(colors, brightness);
  final derived = ColorScheme.fromSeed(
    seedColor: _parseColor(colors.seed) ?? _fallbackSeed,
    brightness: brightness,
  );

  final primary = _parseColor(colors.primary) ?? derived.primary;
  /* Also the color of texts: derived from the seed, it can be read on every surface,
     which the primary color of a theme file does not guarantee */
  final secondary = _parseColor(colors.secondary) ?? derived.primary;
  final tertiary = _parseColor(colors.tertiary) ?? derived.tertiary;
  final error = _parseColor(colors.error) ?? _defaultErrorOf(brightness);

  Color tintCardWith(Color accent) => tintCard(neutrals.card, accent);

  return ColorScheme(
    brightness: brightness,

    /* Accents */
    primary: primary,
    onPrimary: readableTextColorOn(primary),
    primaryContainer: tintCardWith(primary),
    onPrimaryContainer: neutrals.text,
    secondary: secondary,
    onSecondary: readableTextColorOn(secondary),
    secondaryContainer: tintCardWith(secondary),
    onSecondaryContainer: neutrals.text,
    tertiary: tertiary,
    onTertiary: readableTextColorOn(tertiary),
    tertiaryContainer: tintCardWith(tertiary),
    onTertiaryContainer: neutrals.text,
    error: error,
    onError: readableTextColorOn(error),
    errorContainer: tintCardWith(error),
    onErrorContainer: neutrals.text,

    /* Surfaces */
    surface: neutrals.background,
    surfaceContainerLowest: neutrals.background,
    surfaceContainerLow: neutrals.card,
    surfaceContainer: neutrals.menu,
    surfaceContainerHigh: neutrals.dialog,
    surfaceContainerHighest: neutrals.track,

    /* Material tints the raised surfaces with the primary color by default */
    surfaceTint: Colors.transparent,

    /* Texts and borders */
    onSurface: neutrals.text,
    onSurfaceVariant: neutrals.secondaryText,
    outline: neutrals.controlBorder,
    outlineVariant: neutrals.separator,

    /* Messages at the bottom of the screen, in the opposite brightness */
    inverseSurface: neutrals.text,
    onInverseSurface: neutrals.background,
    inversePrimary: derived.inversePrimary,
  );
}

/// The color of a [card] with a hint of [accent], light enough for the texts of the theme
/// to stay readable on it.
Color tintCard(Color card, Color accent) {
  return Color.alphaBlend(accent.withValues(alpha: 0.16), card);
}

NeutralColors _neutralsOf(ThemeColors colors, Brightness brightness) {
  final background = _parseColor(colors.surface);
  if (brightness == Brightness.dark) {
    return NeutralColors.dark(background ?? _darkBackground);
  }

  return NeutralColors.light(background ?? _lightBackground);
}

Color _defaultErrorOf(Brightness brightness) {
  return brightness == Brightness.dark ? _darkError : _lightError;
}

Color? _parseColor(String? hex) {
  if (hex == null) {
    return null;
  }

  final value = parseHexColorValue(hex);
  return value == null ? null : Color(value);
}
