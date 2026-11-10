// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'entry_field.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EntryField {

 String get name; String get value;/// A protected field is hidden by default and encrypted in memory.
 bool get isProtected;
/// Create a copy of EntryField
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EntryFieldCopyWith<EntryField> get copyWith => _$EntryFieldCopyWithImpl<EntryField>(this as EntryField, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EntryField&&(identical(other.name, name) || other.name == name)&&(identical(other.value, value) || other.value == value)&&(identical(other.isProtected, isProtected) || other.isProtected == isProtected));
}


@override
int get hashCode => Object.hash(runtimeType,name,value,isProtected);

@override
String toString() {
  return 'EntryField(name: $name, value: $value, isProtected: $isProtected)';
}


}

/// @nodoc
abstract mixin class $EntryFieldCopyWith<$Res>  {
  factory $EntryFieldCopyWith(EntryField value, $Res Function(EntryField) _then) = _$EntryFieldCopyWithImpl;
@useResult
$Res call({
 String name, String value, bool isProtected
});




}
/// @nodoc
class _$EntryFieldCopyWithImpl<$Res>
    implements $EntryFieldCopyWith<$Res> {
  _$EntryFieldCopyWithImpl(this._self, this._then);

  final EntryField _self;
  final $Res Function(EntryField) _then;

/// Create a copy of EntryField
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? value = null,Object? isProtected = null,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,isProtected: null == isProtected ? _self.isProtected : isProtected // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [EntryField].
extension EntryFieldPatterns on EntryField {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EntryField value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EntryField() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EntryField value)  $default,){
final _that = this;
switch (_that) {
case _EntryField():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EntryField value)?  $default,){
final _that = this;
switch (_that) {
case _EntryField() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String value,  bool isProtected)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EntryField() when $default != null:
return $default(_that.name,_that.value,_that.isProtected);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String value,  bool isProtected)  $default,) {final _that = this;
switch (_that) {
case _EntryField():
return $default(_that.name,_that.value,_that.isProtected);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String value,  bool isProtected)?  $default,) {final _that = this;
switch (_that) {
case _EntryField() when $default != null:
return $default(_that.name,_that.value,_that.isProtected);case _:
  return null;

}
}

}

/// @nodoc


class _EntryField implements EntryField {
  const _EntryField({required this.name, required this.value, required this.isProtected});
  

@override final  String name;
@override final  String value;
/// A protected field is hidden by default and encrypted in memory.
@override final  bool isProtected;

/// Create a copy of EntryField
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EntryFieldCopyWith<_EntryField> get copyWith => __$EntryFieldCopyWithImpl<_EntryField>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EntryField&&(identical(other.name, name) || other.name == name)&&(identical(other.value, value) || other.value == value)&&(identical(other.isProtected, isProtected) || other.isProtected == isProtected));
}


@override
int get hashCode => Object.hash(runtimeType,name,value,isProtected);

@override
String toString() {
  return 'EntryField(name: $name, value: $value, isProtected: $isProtected)';
}


}

/// @nodoc
abstract mixin class _$EntryFieldCopyWith<$Res> implements $EntryFieldCopyWith<$Res> {
  factory _$EntryFieldCopyWith(_EntryField value, $Res Function(_EntryField) _then) = __$EntryFieldCopyWithImpl;
@override @useResult
$Res call({
 String name, String value, bool isProtected
});




}
/// @nodoc
class __$EntryFieldCopyWithImpl<$Res>
    implements _$EntryFieldCopyWith<$Res> {
  __$EntryFieldCopyWithImpl(this._self, this._then);

  final _EntryField _self;
  final $Res Function(_EntryField) _then;

/// Create a copy of EntryField
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? value = null,Object? isProtected = null,}) {
  return _then(_EntryField(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,isProtected: null == isProtected ? _self.isProtected : isProtected // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
