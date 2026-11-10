// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'theme_selection.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ThemeSelection {

 ThemeMode get mode; String get lightThemeId; String get darkThemeId;
/// Create a copy of ThemeSelection
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ThemeSelectionCopyWith<ThemeSelection> get copyWith => _$ThemeSelectionCopyWithImpl<ThemeSelection>(this as ThemeSelection, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ThemeSelection&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.lightThemeId, lightThemeId) || other.lightThemeId == lightThemeId)&&(identical(other.darkThemeId, darkThemeId) || other.darkThemeId == darkThemeId));
}


@override
int get hashCode => Object.hash(runtimeType,mode,lightThemeId,darkThemeId);

@override
String toString() {
  return 'ThemeSelection(mode: $mode, lightThemeId: $lightThemeId, darkThemeId: $darkThemeId)';
}


}

/// @nodoc
abstract mixin class $ThemeSelectionCopyWith<$Res>  {
  factory $ThemeSelectionCopyWith(ThemeSelection value, $Res Function(ThemeSelection) _then) = _$ThemeSelectionCopyWithImpl;
@useResult
$Res call({
 ThemeMode mode, String lightThemeId, String darkThemeId
});




}
/// @nodoc
class _$ThemeSelectionCopyWithImpl<$Res>
    implements $ThemeSelectionCopyWith<$Res> {
  _$ThemeSelectionCopyWithImpl(this._self, this._then);

  final ThemeSelection _self;
  final $Res Function(ThemeSelection) _then;

/// Create a copy of ThemeSelection
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? lightThemeId = null,Object? darkThemeId = null,}) {
  return _then(_self.copyWith(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as ThemeMode,lightThemeId: null == lightThemeId ? _self.lightThemeId : lightThemeId // ignore: cast_nullable_to_non_nullable
as String,darkThemeId: null == darkThemeId ? _self.darkThemeId : darkThemeId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ThemeSelection].
extension ThemeSelectionPatterns on ThemeSelection {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ThemeSelection value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ThemeSelection() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ThemeSelection value)  $default,){
final _that = this;
switch (_that) {
case _ThemeSelection():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ThemeSelection value)?  $default,){
final _that = this;
switch (_that) {
case _ThemeSelection() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ThemeMode mode,  String lightThemeId,  String darkThemeId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ThemeSelection() when $default != null:
return $default(_that.mode,_that.lightThemeId,_that.darkThemeId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ThemeMode mode,  String lightThemeId,  String darkThemeId)  $default,) {final _that = this;
switch (_that) {
case _ThemeSelection():
return $default(_that.mode,_that.lightThemeId,_that.darkThemeId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ThemeMode mode,  String lightThemeId,  String darkThemeId)?  $default,) {final _that = this;
switch (_that) {
case _ThemeSelection() when $default != null:
return $default(_that.mode,_that.lightThemeId,_that.darkThemeId);case _:
  return null;

}
}

}

/// @nodoc


class _ThemeSelection implements ThemeSelection {
  const _ThemeSelection({this.mode = ThemeMode.system, this.lightThemeId = 'subrosa_light', this.darkThemeId = 'subrosa_dark'});
  

@override@JsonKey() final  ThemeMode mode;
@override@JsonKey() final  String lightThemeId;
@override@JsonKey() final  String darkThemeId;

/// Create a copy of ThemeSelection
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ThemeSelectionCopyWith<_ThemeSelection> get copyWith => __$ThemeSelectionCopyWithImpl<_ThemeSelection>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ThemeSelection&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.lightThemeId, lightThemeId) || other.lightThemeId == lightThemeId)&&(identical(other.darkThemeId, darkThemeId) || other.darkThemeId == darkThemeId));
}


@override
int get hashCode => Object.hash(runtimeType,mode,lightThemeId,darkThemeId);

@override
String toString() {
  return 'ThemeSelection(mode: $mode, lightThemeId: $lightThemeId, darkThemeId: $darkThemeId)';
}


}

/// @nodoc
abstract mixin class _$ThemeSelectionCopyWith<$Res> implements $ThemeSelectionCopyWith<$Res> {
  factory _$ThemeSelectionCopyWith(_ThemeSelection value, $Res Function(_ThemeSelection) _then) = __$ThemeSelectionCopyWithImpl;
@override @useResult
$Res call({
 ThemeMode mode, String lightThemeId, String darkThemeId
});




}
/// @nodoc
class __$ThemeSelectionCopyWithImpl<$Res>
    implements _$ThemeSelectionCopyWith<$Res> {
  __$ThemeSelectionCopyWithImpl(this._self, this._then);

  final _ThemeSelection _self;
  final $Res Function(_ThemeSelection) _then;

/// Create a copy of ThemeSelection
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? lightThemeId = null,Object? darkThemeId = null,}) {
  return _then(_ThemeSelection(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as ThemeMode,lightThemeId: null == lightThemeId ? _self.lightThemeId : lightThemeId // ignore: cast_nullable_to_non_nullable
as String,darkThemeId: null == darkThemeId ? _self.darkThemeId : darkThemeId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
