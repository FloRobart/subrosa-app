// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'theme_definition.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ThemeDefinition {

 String get id; String get name;/// `light` or `dark`.
 String get brightness; ThemeColors get colors; ThemeShape get shape; ThemeTypography? get typography;
/// Create a copy of ThemeDefinition
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ThemeDefinitionCopyWith<ThemeDefinition> get copyWith => _$ThemeDefinitionCopyWithImpl<ThemeDefinition>(this as ThemeDefinition, _$identity);

  /// Serializes this ThemeDefinition to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ThemeDefinition&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.brightness, brightness) || other.brightness == brightness)&&(identical(other.colors, colors) || other.colors == colors)&&(identical(other.shape, shape) || other.shape == shape)&&(identical(other.typography, typography) || other.typography == typography));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,brightness,colors,shape,typography);

@override
String toString() {
  return 'ThemeDefinition(id: $id, name: $name, brightness: $brightness, colors: $colors, shape: $shape, typography: $typography)';
}


}

/// @nodoc
abstract mixin class $ThemeDefinitionCopyWith<$Res>  {
  factory $ThemeDefinitionCopyWith(ThemeDefinition value, $Res Function(ThemeDefinition) _then) = _$ThemeDefinitionCopyWithImpl;
@useResult
$Res call({
 String id, String name, String brightness, ThemeColors colors, ThemeShape shape, ThemeTypography? typography
});


$ThemeColorsCopyWith<$Res> get colors;$ThemeShapeCopyWith<$Res> get shape;$ThemeTypographyCopyWith<$Res>? get typography;

}
/// @nodoc
class _$ThemeDefinitionCopyWithImpl<$Res>
    implements $ThemeDefinitionCopyWith<$Res> {
  _$ThemeDefinitionCopyWithImpl(this._self, this._then);

  final ThemeDefinition _self;
  final $Res Function(ThemeDefinition) _then;

/// Create a copy of ThemeDefinition
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? brightness = null,Object? colors = null,Object? shape = null,Object? typography = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,brightness: null == brightness ? _self.brightness : brightness // ignore: cast_nullable_to_non_nullable
as String,colors: null == colors ? _self.colors : colors // ignore: cast_nullable_to_non_nullable
as ThemeColors,shape: null == shape ? _self.shape : shape // ignore: cast_nullable_to_non_nullable
as ThemeShape,typography: freezed == typography ? _self.typography : typography // ignore: cast_nullable_to_non_nullable
as ThemeTypography?,
  ));
}
/// Create a copy of ThemeDefinition
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ThemeColorsCopyWith<$Res> get colors {
  
  return $ThemeColorsCopyWith<$Res>(_self.colors, (value) {
    return _then(_self.copyWith(colors: value));
  });
}/// Create a copy of ThemeDefinition
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ThemeShapeCopyWith<$Res> get shape {
  
  return $ThemeShapeCopyWith<$Res>(_self.shape, (value) {
    return _then(_self.copyWith(shape: value));
  });
}/// Create a copy of ThemeDefinition
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ThemeTypographyCopyWith<$Res>? get typography {
    if (_self.typography == null) {
    return null;
  }

  return $ThemeTypographyCopyWith<$Res>(_self.typography!, (value) {
    return _then(_self.copyWith(typography: value));
  });
}
}


/// Adds pattern-matching-related methods to [ThemeDefinition].
extension ThemeDefinitionPatterns on ThemeDefinition {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ThemeDefinition value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ThemeDefinition() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ThemeDefinition value)  $default,){
final _that = this;
switch (_that) {
case _ThemeDefinition():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ThemeDefinition value)?  $default,){
final _that = this;
switch (_that) {
case _ThemeDefinition() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String brightness,  ThemeColors colors,  ThemeShape shape,  ThemeTypography? typography)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ThemeDefinition() when $default != null:
return $default(_that.id,_that.name,_that.brightness,_that.colors,_that.shape,_that.typography);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String brightness,  ThemeColors colors,  ThemeShape shape,  ThemeTypography? typography)  $default,) {final _that = this;
switch (_that) {
case _ThemeDefinition():
return $default(_that.id,_that.name,_that.brightness,_that.colors,_that.shape,_that.typography);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String brightness,  ThemeColors colors,  ThemeShape shape,  ThemeTypography? typography)?  $default,) {final _that = this;
switch (_that) {
case _ThemeDefinition() when $default != null:
return $default(_that.id,_that.name,_that.brightness,_that.colors,_that.shape,_that.typography);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ThemeDefinition implements ThemeDefinition {
  const _ThemeDefinition({required this.id, required this.name, required this.brightness, required this.colors, this.shape = const ThemeShape(), this.typography});
  factory _ThemeDefinition.fromJson(Map<String, dynamic> json) => _$ThemeDefinitionFromJson(json);

@override final  String id;
@override final  String name;
/// `light` or `dark`.
@override final  String brightness;
@override final  ThemeColors colors;
@override@JsonKey() final  ThemeShape shape;
@override final  ThemeTypography? typography;

/// Create a copy of ThemeDefinition
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ThemeDefinitionCopyWith<_ThemeDefinition> get copyWith => __$ThemeDefinitionCopyWithImpl<_ThemeDefinition>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ThemeDefinitionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ThemeDefinition&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.brightness, brightness) || other.brightness == brightness)&&(identical(other.colors, colors) || other.colors == colors)&&(identical(other.shape, shape) || other.shape == shape)&&(identical(other.typography, typography) || other.typography == typography));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,brightness,colors,shape,typography);

@override
String toString() {
  return 'ThemeDefinition(id: $id, name: $name, brightness: $brightness, colors: $colors, shape: $shape, typography: $typography)';
}


}

/// @nodoc
abstract mixin class _$ThemeDefinitionCopyWith<$Res> implements $ThemeDefinitionCopyWith<$Res> {
  factory _$ThemeDefinitionCopyWith(_ThemeDefinition value, $Res Function(_ThemeDefinition) _then) = __$ThemeDefinitionCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String brightness, ThemeColors colors, ThemeShape shape, ThemeTypography? typography
});


@override $ThemeColorsCopyWith<$Res> get colors;@override $ThemeShapeCopyWith<$Res> get shape;@override $ThemeTypographyCopyWith<$Res>? get typography;

}
/// @nodoc
class __$ThemeDefinitionCopyWithImpl<$Res>
    implements _$ThemeDefinitionCopyWith<$Res> {
  __$ThemeDefinitionCopyWithImpl(this._self, this._then);

  final _ThemeDefinition _self;
  final $Res Function(_ThemeDefinition) _then;

/// Create a copy of ThemeDefinition
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? brightness = null,Object? colors = null,Object? shape = null,Object? typography = freezed,}) {
  return _then(_ThemeDefinition(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,brightness: null == brightness ? _self.brightness : brightness // ignore: cast_nullable_to_non_nullable
as String,colors: null == colors ? _self.colors : colors // ignore: cast_nullable_to_non_nullable
as ThemeColors,shape: null == shape ? _self.shape : shape // ignore: cast_nullable_to_non_nullable
as ThemeShape,typography: freezed == typography ? _self.typography : typography // ignore: cast_nullable_to_non_nullable
as ThemeTypography?,
  ));
}

/// Create a copy of ThemeDefinition
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ThemeColorsCopyWith<$Res> get colors {
  
  return $ThemeColorsCopyWith<$Res>(_self.colors, (value) {
    return _then(_self.copyWith(colors: value));
  });
}/// Create a copy of ThemeDefinition
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ThemeShapeCopyWith<$Res> get shape {
  
  return $ThemeShapeCopyWith<$Res>(_self.shape, (value) {
    return _then(_self.copyWith(shape: value));
  });
}/// Create a copy of ThemeDefinition
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ThemeTypographyCopyWith<$Res>? get typography {
    if (_self.typography == null) {
    return null;
  }

  return $ThemeTypographyCopyWith<$Res>(_self.typography!, (value) {
    return _then(_self.copyWith(typography: value));
  });
}
}


/// @nodoc
mixin _$ThemeColors {

 String get seed; String? get primary; String? get secondary; String? get tertiary; String? get surface; String? get error;
/// Create a copy of ThemeColors
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ThemeColorsCopyWith<ThemeColors> get copyWith => _$ThemeColorsCopyWithImpl<ThemeColors>(this as ThemeColors, _$identity);

  /// Serializes this ThemeColors to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ThemeColors&&(identical(other.seed, seed) || other.seed == seed)&&(identical(other.primary, primary) || other.primary == primary)&&(identical(other.secondary, secondary) || other.secondary == secondary)&&(identical(other.tertiary, tertiary) || other.tertiary == tertiary)&&(identical(other.surface, surface) || other.surface == surface)&&(identical(other.error, error) || other.error == error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,seed,primary,secondary,tertiary,surface,error);

@override
String toString() {
  return 'ThemeColors(seed: $seed, primary: $primary, secondary: $secondary, tertiary: $tertiary, surface: $surface, error: $error)';
}


}

/// @nodoc
abstract mixin class $ThemeColorsCopyWith<$Res>  {
  factory $ThemeColorsCopyWith(ThemeColors value, $Res Function(ThemeColors) _then) = _$ThemeColorsCopyWithImpl;
@useResult
$Res call({
 String seed, String? primary, String? secondary, String? tertiary, String? surface, String? error
});




}
/// @nodoc
class _$ThemeColorsCopyWithImpl<$Res>
    implements $ThemeColorsCopyWith<$Res> {
  _$ThemeColorsCopyWithImpl(this._self, this._then);

  final ThemeColors _self;
  final $Res Function(ThemeColors) _then;

/// Create a copy of ThemeColors
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seed = null,Object? primary = freezed,Object? secondary = freezed,Object? tertiary = freezed,Object? surface = freezed,Object? error = freezed,}) {
  return _then(_self.copyWith(
seed: null == seed ? _self.seed : seed // ignore: cast_nullable_to_non_nullable
as String,primary: freezed == primary ? _self.primary : primary // ignore: cast_nullable_to_non_nullable
as String?,secondary: freezed == secondary ? _self.secondary : secondary // ignore: cast_nullable_to_non_nullable
as String?,tertiary: freezed == tertiary ? _self.tertiary : tertiary // ignore: cast_nullable_to_non_nullable
as String?,surface: freezed == surface ? _self.surface : surface // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ThemeColors].
extension ThemeColorsPatterns on ThemeColors {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ThemeColors value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ThemeColors() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ThemeColors value)  $default,){
final _that = this;
switch (_that) {
case _ThemeColors():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ThemeColors value)?  $default,){
final _that = this;
switch (_that) {
case _ThemeColors() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String seed,  String? primary,  String? secondary,  String? tertiary,  String? surface,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ThemeColors() when $default != null:
return $default(_that.seed,_that.primary,_that.secondary,_that.tertiary,_that.surface,_that.error);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String seed,  String? primary,  String? secondary,  String? tertiary,  String? surface,  String? error)  $default,) {final _that = this;
switch (_that) {
case _ThemeColors():
return $default(_that.seed,_that.primary,_that.secondary,_that.tertiary,_that.surface,_that.error);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String seed,  String? primary,  String? secondary,  String? tertiary,  String? surface,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _ThemeColors() when $default != null:
return $default(_that.seed,_that.primary,_that.secondary,_that.tertiary,_that.surface,_that.error);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ThemeColors implements ThemeColors {
  const _ThemeColors({required this.seed, this.primary, this.secondary, this.tertiary, this.surface, this.error});
  factory _ThemeColors.fromJson(Map<String, dynamic> json) => _$ThemeColorsFromJson(json);

@override final  String seed;
@override final  String? primary;
@override final  String? secondary;
@override final  String? tertiary;
@override final  String? surface;
@override final  String? error;

/// Create a copy of ThemeColors
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ThemeColorsCopyWith<_ThemeColors> get copyWith => __$ThemeColorsCopyWithImpl<_ThemeColors>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ThemeColorsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ThemeColors&&(identical(other.seed, seed) || other.seed == seed)&&(identical(other.primary, primary) || other.primary == primary)&&(identical(other.secondary, secondary) || other.secondary == secondary)&&(identical(other.tertiary, tertiary) || other.tertiary == tertiary)&&(identical(other.surface, surface) || other.surface == surface)&&(identical(other.error, error) || other.error == error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,seed,primary,secondary,tertiary,surface,error);

@override
String toString() {
  return 'ThemeColors(seed: $seed, primary: $primary, secondary: $secondary, tertiary: $tertiary, surface: $surface, error: $error)';
}


}

/// @nodoc
abstract mixin class _$ThemeColorsCopyWith<$Res> implements $ThemeColorsCopyWith<$Res> {
  factory _$ThemeColorsCopyWith(_ThemeColors value, $Res Function(_ThemeColors) _then) = __$ThemeColorsCopyWithImpl;
@override @useResult
$Res call({
 String seed, String? primary, String? secondary, String? tertiary, String? surface, String? error
});




}
/// @nodoc
class __$ThemeColorsCopyWithImpl<$Res>
    implements _$ThemeColorsCopyWith<$Res> {
  __$ThemeColorsCopyWithImpl(this._self, this._then);

  final _ThemeColors _self;
  final $Res Function(_ThemeColors) _then;

/// Create a copy of ThemeColors
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? seed = null,Object? primary = freezed,Object? secondary = freezed,Object? tertiary = freezed,Object? surface = freezed,Object? error = freezed,}) {
  return _then(_ThemeColors(
seed: null == seed ? _self.seed : seed // ignore: cast_nullable_to_non_nullable
as String,primary: freezed == primary ? _self.primary : primary // ignore: cast_nullable_to_non_nullable
as String?,secondary: freezed == secondary ? _self.secondary : secondary // ignore: cast_nullable_to_non_nullable
as String?,tertiary: freezed == tertiary ? _self.tertiary : tertiary // ignore: cast_nullable_to_non_nullable
as String?,surface: freezed == surface ? _self.surface : surface // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ThemeShape {

 double get borderRadius;
/// Create a copy of ThemeShape
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ThemeShapeCopyWith<ThemeShape> get copyWith => _$ThemeShapeCopyWithImpl<ThemeShape>(this as ThemeShape, _$identity);

  /// Serializes this ThemeShape to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ThemeShape&&(identical(other.borderRadius, borderRadius) || other.borderRadius == borderRadius));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,borderRadius);

@override
String toString() {
  return 'ThemeShape(borderRadius: $borderRadius)';
}


}

/// @nodoc
abstract mixin class $ThemeShapeCopyWith<$Res>  {
  factory $ThemeShapeCopyWith(ThemeShape value, $Res Function(ThemeShape) _then) = _$ThemeShapeCopyWithImpl;
@useResult
$Res call({
 double borderRadius
});




}
/// @nodoc
class _$ThemeShapeCopyWithImpl<$Res>
    implements $ThemeShapeCopyWith<$Res> {
  _$ThemeShapeCopyWithImpl(this._self, this._then);

  final ThemeShape _self;
  final $Res Function(ThemeShape) _then;

/// Create a copy of ThemeShape
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? borderRadius = null,}) {
  return _then(_self.copyWith(
borderRadius: null == borderRadius ? _self.borderRadius : borderRadius // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [ThemeShape].
extension ThemeShapePatterns on ThemeShape {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ThemeShape value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ThemeShape() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ThemeShape value)  $default,){
final _that = this;
switch (_that) {
case _ThemeShape():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ThemeShape value)?  $default,){
final _that = this;
switch (_that) {
case _ThemeShape() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double borderRadius)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ThemeShape() when $default != null:
return $default(_that.borderRadius);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double borderRadius)  $default,) {final _that = this;
switch (_that) {
case _ThemeShape():
return $default(_that.borderRadius);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double borderRadius)?  $default,) {final _that = this;
switch (_that) {
case _ThemeShape() when $default != null:
return $default(_that.borderRadius);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ThemeShape implements ThemeShape {
  const _ThemeShape({this.borderRadius = 12});
  factory _ThemeShape.fromJson(Map<String, dynamic> json) => _$ThemeShapeFromJson(json);

@override@JsonKey() final  double borderRadius;

/// Create a copy of ThemeShape
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ThemeShapeCopyWith<_ThemeShape> get copyWith => __$ThemeShapeCopyWithImpl<_ThemeShape>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ThemeShapeToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ThemeShape&&(identical(other.borderRadius, borderRadius) || other.borderRadius == borderRadius));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,borderRadius);

@override
String toString() {
  return 'ThemeShape(borderRadius: $borderRadius)';
}


}

/// @nodoc
abstract mixin class _$ThemeShapeCopyWith<$Res> implements $ThemeShapeCopyWith<$Res> {
  factory _$ThemeShapeCopyWith(_ThemeShape value, $Res Function(_ThemeShape) _then) = __$ThemeShapeCopyWithImpl;
@override @useResult
$Res call({
 double borderRadius
});




}
/// @nodoc
class __$ThemeShapeCopyWithImpl<$Res>
    implements _$ThemeShapeCopyWith<$Res> {
  __$ThemeShapeCopyWithImpl(this._self, this._then);

  final _ThemeShape _self;
  final $Res Function(_ThemeShape) _then;

/// Create a copy of ThemeShape
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? borderRadius = null,}) {
  return _then(_ThemeShape(
borderRadius: null == borderRadius ? _self.borderRadius : borderRadius // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$ThemeTypography {

 String? get fontFamily;
/// Create a copy of ThemeTypography
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ThemeTypographyCopyWith<ThemeTypography> get copyWith => _$ThemeTypographyCopyWithImpl<ThemeTypography>(this as ThemeTypography, _$identity);

  /// Serializes this ThemeTypography to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ThemeTypography&&(identical(other.fontFamily, fontFamily) || other.fontFamily == fontFamily));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fontFamily);

@override
String toString() {
  return 'ThemeTypography(fontFamily: $fontFamily)';
}


}

/// @nodoc
abstract mixin class $ThemeTypographyCopyWith<$Res>  {
  factory $ThemeTypographyCopyWith(ThemeTypography value, $Res Function(ThemeTypography) _then) = _$ThemeTypographyCopyWithImpl;
@useResult
$Res call({
 String? fontFamily
});




}
/// @nodoc
class _$ThemeTypographyCopyWithImpl<$Res>
    implements $ThemeTypographyCopyWith<$Res> {
  _$ThemeTypographyCopyWithImpl(this._self, this._then);

  final ThemeTypography _self;
  final $Res Function(ThemeTypography) _then;

/// Create a copy of ThemeTypography
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fontFamily = freezed,}) {
  return _then(_self.copyWith(
fontFamily: freezed == fontFamily ? _self.fontFamily : fontFamily // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ThemeTypography].
extension ThemeTypographyPatterns on ThemeTypography {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ThemeTypography value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ThemeTypography() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ThemeTypography value)  $default,){
final _that = this;
switch (_that) {
case _ThemeTypography():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ThemeTypography value)?  $default,){
final _that = this;
switch (_that) {
case _ThemeTypography() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? fontFamily)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ThemeTypography() when $default != null:
return $default(_that.fontFamily);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? fontFamily)  $default,) {final _that = this;
switch (_that) {
case _ThemeTypography():
return $default(_that.fontFamily);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? fontFamily)?  $default,) {final _that = this;
switch (_that) {
case _ThemeTypography() when $default != null:
return $default(_that.fontFamily);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ThemeTypography implements ThemeTypography {
  const _ThemeTypography({this.fontFamily});
  factory _ThemeTypography.fromJson(Map<String, dynamic> json) => _$ThemeTypographyFromJson(json);

@override final  String? fontFamily;

/// Create a copy of ThemeTypography
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ThemeTypographyCopyWith<_ThemeTypography> get copyWith => __$ThemeTypographyCopyWithImpl<_ThemeTypography>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ThemeTypographyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ThemeTypography&&(identical(other.fontFamily, fontFamily) || other.fontFamily == fontFamily));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fontFamily);

@override
String toString() {
  return 'ThemeTypography(fontFamily: $fontFamily)';
}


}

/// @nodoc
abstract mixin class _$ThemeTypographyCopyWith<$Res> implements $ThemeTypographyCopyWith<$Res> {
  factory _$ThemeTypographyCopyWith(_ThemeTypography value, $Res Function(_ThemeTypography) _then) = __$ThemeTypographyCopyWithImpl;
@override @useResult
$Res call({
 String? fontFamily
});




}
/// @nodoc
class __$ThemeTypographyCopyWithImpl<$Res>
    implements _$ThemeTypographyCopyWith<$Res> {
  __$ThemeTypographyCopyWithImpl(this._self, this._then);

  final _ThemeTypography _self;
  final $Res Function(_ThemeTypography) _then;

/// Create a copy of ThemeTypography
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fontFamily = freezed,}) {
  return _then(_ThemeTypography(
fontFamily: freezed == fontFamily ? _self.fontFamily : fontFamily // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
