import 'package:freezed_annotation/freezed_annotation.dart';

part 'theme_definition.freezed.dart';
part 'theme_definition.g.dart';

/// A theme described in a JSON file, bundled with the application or imported by the user.
///
/// Example:
/// ```json
/// {
///   "id": "mon_theme", "name": "Mon thème", "brightness": "dark",
///   "colors": { "seed": "#7C4DFF", "primary": "#B39DFF" },
///   "shape": { "borderRadius": 16 },
///   "typography": { "fontFamily": "Roboto" }
/// }
/// ```
@freezed
abstract class ThemeDefinition with _$ThemeDefinition {
  const factory ThemeDefinition({
    required String id,
    required String name,

    /// `light` or `dark`.
    required String brightness,
    required ThemeColors colors,
    @Default(ThemeShape()) ThemeShape shape,
    ThemeTypography? typography,
  }) = _ThemeDefinition;

  factory ThemeDefinition.fromJson(Map<String, dynamic> json) =>
      _$ThemeDefinitionFromJson(json);
}

/// Colors of a theme, as `#RRGGBB` strings. Only the seed is required: the accents are
/// derived from it unless they are given, and the surface, the background of the screens,
/// is black or light grey by default.
@freezed
abstract class ThemeColors with _$ThemeColors {
  const factory ThemeColors({
    required String seed,
    String? primary,
    String? secondary,
    String? tertiary,
    String? surface,
    String? error,
  }) = _ThemeColors;

  factory ThemeColors.fromJson(Map<String, dynamic> json) =>
      _$ThemeColorsFromJson(json);
}

/// Shape of the cards, buttons and fields.
@freezed
abstract class ThemeShape with _$ThemeShape {
  const factory ThemeShape({@Default(12) double borderRadius}) = _ThemeShape;

  factory ThemeShape.fromJson(Map<String, dynamic> json) =>
      _$ThemeShapeFromJson(json);
}

/// Font of the theme, the font family must be bundled with the application.
@freezed
abstract class ThemeTypography with _$ThemeTypography {
  const factory ThemeTypography({String? fontFamily}) = _ThemeTypography;

  factory ThemeTypography.fromJson(Map<String, dynamic> json) =>
      _$ThemeTypographyFromJson(json);
}
