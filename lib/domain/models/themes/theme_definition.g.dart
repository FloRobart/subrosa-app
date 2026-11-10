// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'theme_definition.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ThemeDefinition _$ThemeDefinitionFromJson(Map<String, dynamic> json) =>
    _ThemeDefinition(
      id: json['id'] as String,
      name: json['name'] as String,
      brightness: json['brightness'] as String,
      colors: ThemeColors.fromJson(json['colors'] as Map<String, dynamic>),
      shape: json['shape'] == null
          ? const ThemeShape()
          : ThemeShape.fromJson(json['shape'] as Map<String, dynamic>),
      typography: json['typography'] == null
          ? null
          : ThemeTypography.fromJson(
              json['typography'] as Map<String, dynamic>,
            ),
    );

Map<String, dynamic> _$ThemeDefinitionToJson(_ThemeDefinition instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'brightness': instance.brightness,
      'colors': instance.colors,
      'shape': instance.shape,
      'typography': instance.typography,
    };

_ThemeColors _$ThemeColorsFromJson(Map<String, dynamic> json) => _ThemeColors(
  seed: json['seed'] as String,
  primary: json['primary'] as String?,
  secondary: json['secondary'] as String?,
  tertiary: json['tertiary'] as String?,
  surface: json['surface'] as String?,
  error: json['error'] as String?,
);

Map<String, dynamic> _$ThemeColorsToJson(_ThemeColors instance) =>
    <String, dynamic>{
      'seed': instance.seed,
      'primary': instance.primary,
      'secondary': instance.secondary,
      'tertiary': instance.tertiary,
      'surface': instance.surface,
      'error': instance.error,
    };

_ThemeShape _$ThemeShapeFromJson(Map<String, dynamic> json) =>
    _ThemeShape(borderRadius: (json['borderRadius'] as num?)?.toDouble() ?? 12);

Map<String, dynamic> _$ThemeShapeToJson(_ThemeShape instance) =>
    <String, dynamic>{'borderRadius': instance.borderRadius};

_ThemeTypography _$ThemeTypographyFromJson(Map<String, dynamic> json) =>
    _ThemeTypography(fontFamily: json['fontFamily'] as String?);

Map<String, dynamic> _$ThemeTypographyToJson(_ThemeTypography instance) =>
    <String, dynamic>{'fontFamily': instance.fontFamily};
