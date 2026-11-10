// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'remote_vault.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RemoteVault {

 String get id; String get name; int get sizeBytes; String get contentSha256; int get version; DateTime get createdAt; DateTime get updatedAt;
/// Create a copy of RemoteVault
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RemoteVaultCopyWith<RemoteVault> get copyWith => _$RemoteVaultCopyWithImpl<RemoteVault>(this as RemoteVault, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RemoteVault&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.contentSha256, contentSha256) || other.contentSha256 == contentSha256)&&(identical(other.version, version) || other.version == version)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,sizeBytes,contentSha256,version,createdAt,updatedAt);

@override
String toString() {
  return 'RemoteVault(id: $id, name: $name, sizeBytes: $sizeBytes, contentSha256: $contentSha256, version: $version, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $RemoteVaultCopyWith<$Res>  {
  factory $RemoteVaultCopyWith(RemoteVault value, $Res Function(RemoteVault) _then) = _$RemoteVaultCopyWithImpl;
@useResult
$Res call({
 String id, String name, int sizeBytes, String contentSha256, int version, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class _$RemoteVaultCopyWithImpl<$Res>
    implements $RemoteVaultCopyWith<$Res> {
  _$RemoteVaultCopyWithImpl(this._self, this._then);

  final RemoteVault _self;
  final $Res Function(RemoteVault) _then;

/// Create a copy of RemoteVault
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? sizeBytes = null,Object? contentSha256 = null,Object? version = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,contentSha256: null == contentSha256 ? _self.contentSha256 : contentSha256 // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [RemoteVault].
extension RemoteVaultPatterns on RemoteVault {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RemoteVault value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RemoteVault() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RemoteVault value)  $default,){
final _that = this;
switch (_that) {
case _RemoteVault():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RemoteVault value)?  $default,){
final _that = this;
switch (_that) {
case _RemoteVault() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int sizeBytes,  String contentSha256,  int version,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RemoteVault() when $default != null:
return $default(_that.id,_that.name,_that.sizeBytes,_that.contentSha256,_that.version,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int sizeBytes,  String contentSha256,  int version,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _RemoteVault():
return $default(_that.id,_that.name,_that.sizeBytes,_that.contentSha256,_that.version,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int sizeBytes,  String contentSha256,  int version,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _RemoteVault() when $default != null:
return $default(_that.id,_that.name,_that.sizeBytes,_that.contentSha256,_that.version,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc


class _RemoteVault implements RemoteVault {
  const _RemoteVault({required this.id, required this.name, required this.sizeBytes, required this.contentSha256, required this.version, required this.createdAt, required this.updatedAt});
  

@override final  String id;
@override final  String name;
@override final  int sizeBytes;
@override final  String contentSha256;
@override final  int version;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;

/// Create a copy of RemoteVault
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RemoteVaultCopyWith<_RemoteVault> get copyWith => __$RemoteVaultCopyWithImpl<_RemoteVault>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RemoteVault&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.contentSha256, contentSha256) || other.contentSha256 == contentSha256)&&(identical(other.version, version) || other.version == version)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,sizeBytes,contentSha256,version,createdAt,updatedAt);

@override
String toString() {
  return 'RemoteVault(id: $id, name: $name, sizeBytes: $sizeBytes, contentSha256: $contentSha256, version: $version, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$RemoteVaultCopyWith<$Res> implements $RemoteVaultCopyWith<$Res> {
  factory _$RemoteVaultCopyWith(_RemoteVault value, $Res Function(_RemoteVault) _then) = __$RemoteVaultCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int sizeBytes, String contentSha256, int version, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class __$RemoteVaultCopyWithImpl<$Res>
    implements _$RemoteVaultCopyWith<$Res> {
  __$RemoteVaultCopyWithImpl(this._self, this._then);

  final _RemoteVault _self;
  final $Res Function(_RemoteVault) _then;

/// Create a copy of RemoteVault
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? sizeBytes = null,Object? contentSha256 = null,Object? version = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_RemoteVault(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,contentSha256: null == contentSha256 ? _self.contentSha256 : contentSha256 // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
