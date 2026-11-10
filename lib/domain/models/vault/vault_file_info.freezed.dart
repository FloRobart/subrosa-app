// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'vault_file_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$VaultFileInfo {

/// Absolute path of the `.kdbx` file.
 String get path;/// File name shown to the user.
 String get name;/// True when the file lives outside the private storage of the application (desktop only).
 bool get isExternal;
/// Create a copy of VaultFileInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VaultFileInfoCopyWith<VaultFileInfo> get copyWith => _$VaultFileInfoCopyWithImpl<VaultFileInfo>(this as VaultFileInfo, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VaultFileInfo&&(identical(other.path, path) || other.path == path)&&(identical(other.name, name) || other.name == name)&&(identical(other.isExternal, isExternal) || other.isExternal == isExternal));
}


@override
int get hashCode => Object.hash(runtimeType,path,name,isExternal);

@override
String toString() {
  return 'VaultFileInfo(path: $path, name: $name, isExternal: $isExternal)';
}


}

/// @nodoc
abstract mixin class $VaultFileInfoCopyWith<$Res>  {
  factory $VaultFileInfoCopyWith(VaultFileInfo value, $Res Function(VaultFileInfo) _then) = _$VaultFileInfoCopyWithImpl;
@useResult
$Res call({
 String path, String name, bool isExternal
});




}
/// @nodoc
class _$VaultFileInfoCopyWithImpl<$Res>
    implements $VaultFileInfoCopyWith<$Res> {
  _$VaultFileInfoCopyWithImpl(this._self, this._then);

  final VaultFileInfo _self;
  final $Res Function(VaultFileInfo) _then;

/// Create a copy of VaultFileInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? path = null,Object? name = null,Object? isExternal = null,}) {
  return _then(_self.copyWith(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,isExternal: null == isExternal ? _self.isExternal : isExternal // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [VaultFileInfo].
extension VaultFileInfoPatterns on VaultFileInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VaultFileInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VaultFileInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VaultFileInfo value)  $default,){
final _that = this;
switch (_that) {
case _VaultFileInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VaultFileInfo value)?  $default,){
final _that = this;
switch (_that) {
case _VaultFileInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String path,  String name,  bool isExternal)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VaultFileInfo() when $default != null:
return $default(_that.path,_that.name,_that.isExternal);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String path,  String name,  bool isExternal)  $default,) {final _that = this;
switch (_that) {
case _VaultFileInfo():
return $default(_that.path,_that.name,_that.isExternal);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String path,  String name,  bool isExternal)?  $default,) {final _that = this;
switch (_that) {
case _VaultFileInfo() when $default != null:
return $default(_that.path,_that.name,_that.isExternal);case _:
  return null;

}
}

}

/// @nodoc


class _VaultFileInfo implements VaultFileInfo {
  const _VaultFileInfo({required this.path, required this.name, required this.isExternal});
  

/// Absolute path of the `.kdbx` file.
@override final  String path;
/// File name shown to the user.
@override final  String name;
/// True when the file lives outside the private storage of the application (desktop only).
@override final  bool isExternal;

/// Create a copy of VaultFileInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VaultFileInfoCopyWith<_VaultFileInfo> get copyWith => __$VaultFileInfoCopyWithImpl<_VaultFileInfo>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VaultFileInfo&&(identical(other.path, path) || other.path == path)&&(identical(other.name, name) || other.name == name)&&(identical(other.isExternal, isExternal) || other.isExternal == isExternal));
}


@override
int get hashCode => Object.hash(runtimeType,path,name,isExternal);

@override
String toString() {
  return 'VaultFileInfo(path: $path, name: $name, isExternal: $isExternal)';
}


}

/// @nodoc
abstract mixin class _$VaultFileInfoCopyWith<$Res> implements $VaultFileInfoCopyWith<$Res> {
  factory _$VaultFileInfoCopyWith(_VaultFileInfo value, $Res Function(_VaultFileInfo) _then) = __$VaultFileInfoCopyWithImpl;
@override @useResult
$Res call({
 String path, String name, bool isExternal
});




}
/// @nodoc
class __$VaultFileInfoCopyWithImpl<$Res>
    implements _$VaultFileInfoCopyWith<$Res> {
  __$VaultFileInfoCopyWithImpl(this._self, this._then);

  final _VaultFileInfo _self;
  final $Res Function(_VaultFileInfo) _then;

/// Create a copy of VaultFileInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? path = null,Object? name = null,Object? isExternal = null,}) {
  return _then(_VaultFileInfo(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,isExternal: null == isExternal ? _self.isExternal : isExternal // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
