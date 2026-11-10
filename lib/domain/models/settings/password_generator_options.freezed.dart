// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'password_generator_options.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PasswordGeneratorOptions {

 int get length; bool get useUppercase; bool get useLowercase; bool get useDigits; bool get useSymbols;
/// Create a copy of PasswordGeneratorOptions
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PasswordGeneratorOptionsCopyWith<PasswordGeneratorOptions> get copyWith => _$PasswordGeneratorOptionsCopyWithImpl<PasswordGeneratorOptions>(this as PasswordGeneratorOptions, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PasswordGeneratorOptions&&(identical(other.length, length) || other.length == length)&&(identical(other.useUppercase, useUppercase) || other.useUppercase == useUppercase)&&(identical(other.useLowercase, useLowercase) || other.useLowercase == useLowercase)&&(identical(other.useDigits, useDigits) || other.useDigits == useDigits)&&(identical(other.useSymbols, useSymbols) || other.useSymbols == useSymbols));
}


@override
int get hashCode => Object.hash(runtimeType,length,useUppercase,useLowercase,useDigits,useSymbols);

@override
String toString() {
  return 'PasswordGeneratorOptions(length: $length, useUppercase: $useUppercase, useLowercase: $useLowercase, useDigits: $useDigits, useSymbols: $useSymbols)';
}


}

/// @nodoc
abstract mixin class $PasswordGeneratorOptionsCopyWith<$Res>  {
  factory $PasswordGeneratorOptionsCopyWith(PasswordGeneratorOptions value, $Res Function(PasswordGeneratorOptions) _then) = _$PasswordGeneratorOptionsCopyWithImpl;
@useResult
$Res call({
 int length, bool useUppercase, bool useLowercase, bool useDigits, bool useSymbols
});




}
/// @nodoc
class _$PasswordGeneratorOptionsCopyWithImpl<$Res>
    implements $PasswordGeneratorOptionsCopyWith<$Res> {
  _$PasswordGeneratorOptionsCopyWithImpl(this._self, this._then);

  final PasswordGeneratorOptions _self;
  final $Res Function(PasswordGeneratorOptions) _then;

/// Create a copy of PasswordGeneratorOptions
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? length = null,Object? useUppercase = null,Object? useLowercase = null,Object? useDigits = null,Object? useSymbols = null,}) {
  return _then(_self.copyWith(
length: null == length ? _self.length : length // ignore: cast_nullable_to_non_nullable
as int,useUppercase: null == useUppercase ? _self.useUppercase : useUppercase // ignore: cast_nullable_to_non_nullable
as bool,useLowercase: null == useLowercase ? _self.useLowercase : useLowercase // ignore: cast_nullable_to_non_nullable
as bool,useDigits: null == useDigits ? _self.useDigits : useDigits // ignore: cast_nullable_to_non_nullable
as bool,useSymbols: null == useSymbols ? _self.useSymbols : useSymbols // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PasswordGeneratorOptions].
extension PasswordGeneratorOptionsPatterns on PasswordGeneratorOptions {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PasswordGeneratorOptions value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PasswordGeneratorOptions() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PasswordGeneratorOptions value)  $default,){
final _that = this;
switch (_that) {
case _PasswordGeneratorOptions():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PasswordGeneratorOptions value)?  $default,){
final _that = this;
switch (_that) {
case _PasswordGeneratorOptions() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int length,  bool useUppercase,  bool useLowercase,  bool useDigits,  bool useSymbols)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PasswordGeneratorOptions() when $default != null:
return $default(_that.length,_that.useUppercase,_that.useLowercase,_that.useDigits,_that.useSymbols);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int length,  bool useUppercase,  bool useLowercase,  bool useDigits,  bool useSymbols)  $default,) {final _that = this;
switch (_that) {
case _PasswordGeneratorOptions():
return $default(_that.length,_that.useUppercase,_that.useLowercase,_that.useDigits,_that.useSymbols);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int length,  bool useUppercase,  bool useLowercase,  bool useDigits,  bool useSymbols)?  $default,) {final _that = this;
switch (_that) {
case _PasswordGeneratorOptions() when $default != null:
return $default(_that.length,_that.useUppercase,_that.useLowercase,_that.useDigits,_that.useSymbols);case _:
  return null;

}
}

}

/// @nodoc


class _PasswordGeneratorOptions implements PasswordGeneratorOptions {
  const _PasswordGeneratorOptions({this.length = Constantes.defaultGeneratedPasswordLength, this.useUppercase = true, this.useLowercase = true, this.useDigits = true, this.useSymbols = true});
  

@override@JsonKey() final  int length;
@override@JsonKey() final  bool useUppercase;
@override@JsonKey() final  bool useLowercase;
@override@JsonKey() final  bool useDigits;
@override@JsonKey() final  bool useSymbols;

/// Create a copy of PasswordGeneratorOptions
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PasswordGeneratorOptionsCopyWith<_PasswordGeneratorOptions> get copyWith => __$PasswordGeneratorOptionsCopyWithImpl<_PasswordGeneratorOptions>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PasswordGeneratorOptions&&(identical(other.length, length) || other.length == length)&&(identical(other.useUppercase, useUppercase) || other.useUppercase == useUppercase)&&(identical(other.useLowercase, useLowercase) || other.useLowercase == useLowercase)&&(identical(other.useDigits, useDigits) || other.useDigits == useDigits)&&(identical(other.useSymbols, useSymbols) || other.useSymbols == useSymbols));
}


@override
int get hashCode => Object.hash(runtimeType,length,useUppercase,useLowercase,useDigits,useSymbols);

@override
String toString() {
  return 'PasswordGeneratorOptions(length: $length, useUppercase: $useUppercase, useLowercase: $useLowercase, useDigits: $useDigits, useSymbols: $useSymbols)';
}


}

/// @nodoc
abstract mixin class _$PasswordGeneratorOptionsCopyWith<$Res> implements $PasswordGeneratorOptionsCopyWith<$Res> {
  factory _$PasswordGeneratorOptionsCopyWith(_PasswordGeneratorOptions value, $Res Function(_PasswordGeneratorOptions) _then) = __$PasswordGeneratorOptionsCopyWithImpl;
@override @useResult
$Res call({
 int length, bool useUppercase, bool useLowercase, bool useDigits, bool useSymbols
});




}
/// @nodoc
class __$PasswordGeneratorOptionsCopyWithImpl<$Res>
    implements _$PasswordGeneratorOptionsCopyWith<$Res> {
  __$PasswordGeneratorOptionsCopyWithImpl(this._self, this._then);

  final _PasswordGeneratorOptions _self;
  final $Res Function(_PasswordGeneratorOptions) _then;

/// Create a copy of PasswordGeneratorOptions
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? length = null,Object? useUppercase = null,Object? useLowercase = null,Object? useDigits = null,Object? useSymbols = null,}) {
  return _then(_PasswordGeneratorOptions(
length: null == length ? _self.length : length // ignore: cast_nullable_to_non_nullable
as int,useUppercase: null == useUppercase ? _self.useUppercase : useUppercase // ignore: cast_nullable_to_non_nullable
as bool,useLowercase: null == useLowercase ? _self.useLowercase : useLowercase // ignore: cast_nullable_to_non_nullable
as bool,useDigits: null == useDigits ? _self.useDigits : useDigits // ignore: cast_nullable_to_non_nullable
as bool,useSymbols: null == useSymbols ? _self.useSymbols : useSymbols // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
