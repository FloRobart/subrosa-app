// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'vault_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VaultDto {

 String get id;@JsonKey(name: 'user_id') int get userId; String get name;@JsonKey(name: 'size_bytes') int get sizeBytes;@JsonKey(name: 'content_sha256') String get contentSha256; int get version;@JsonKey(name: 'created_at') String get createdAt;@JsonKey(name: 'updated_at') String get updatedAt;
/// Create a copy of VaultDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VaultDtoCopyWith<VaultDto> get copyWith => _$VaultDtoCopyWithImpl<VaultDto>(this as VaultDto, _$identity);

  /// Serializes this VaultDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VaultDto&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.contentSha256, contentSha256) || other.contentSha256 == contentSha256)&&(identical(other.version, version) || other.version == version)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,name,sizeBytes,contentSha256,version,createdAt,updatedAt);

@override
String toString() {
  return 'VaultDto(id: $id, userId: $userId, name: $name, sizeBytes: $sizeBytes, contentSha256: $contentSha256, version: $version, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $VaultDtoCopyWith<$Res>  {
  factory $VaultDtoCopyWith(VaultDto value, $Res Function(VaultDto) _then) = _$VaultDtoCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'user_id') int userId, String name,@JsonKey(name: 'size_bytes') int sizeBytes,@JsonKey(name: 'content_sha256') String contentSha256, int version,@JsonKey(name: 'created_at') String createdAt,@JsonKey(name: 'updated_at') String updatedAt
});




}
/// @nodoc
class _$VaultDtoCopyWithImpl<$Res>
    implements $VaultDtoCopyWith<$Res> {
  _$VaultDtoCopyWithImpl(this._self, this._then);

  final VaultDto _self;
  final $Res Function(VaultDto) _then;

/// Create a copy of VaultDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? name = null,Object? sizeBytes = null,Object? contentSha256 = null,Object? version = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,contentSha256: null == contentSha256 ? _self.contentSha256 : contentSha256 // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [VaultDto].
extension VaultDtoPatterns on VaultDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VaultDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VaultDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VaultDto value)  $default,){
final _that = this;
switch (_that) {
case _VaultDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VaultDto value)?  $default,){
final _that = this;
switch (_that) {
case _VaultDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  int userId,  String name, @JsonKey(name: 'size_bytes')  int sizeBytes, @JsonKey(name: 'content_sha256')  String contentSha256,  int version, @JsonKey(name: 'created_at')  String createdAt, @JsonKey(name: 'updated_at')  String updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VaultDto() when $default != null:
return $default(_that.id,_that.userId,_that.name,_that.sizeBytes,_that.contentSha256,_that.version,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  int userId,  String name, @JsonKey(name: 'size_bytes')  int sizeBytes, @JsonKey(name: 'content_sha256')  String contentSha256,  int version, @JsonKey(name: 'created_at')  String createdAt, @JsonKey(name: 'updated_at')  String updatedAt)  $default,) {final _that = this;
switch (_that) {
case _VaultDto():
return $default(_that.id,_that.userId,_that.name,_that.sizeBytes,_that.contentSha256,_that.version,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'user_id')  int userId,  String name, @JsonKey(name: 'size_bytes')  int sizeBytes, @JsonKey(name: 'content_sha256')  String contentSha256,  int version, @JsonKey(name: 'created_at')  String createdAt, @JsonKey(name: 'updated_at')  String updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _VaultDto() when $default != null:
return $default(_that.id,_that.userId,_that.name,_that.sizeBytes,_that.contentSha256,_that.version,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VaultDto implements VaultDto {
  const _VaultDto({required this.id, @JsonKey(name: 'user_id') required this.userId, required this.name, @JsonKey(name: 'size_bytes') required this.sizeBytes, @JsonKey(name: 'content_sha256') required this.contentSha256, required this.version, @JsonKey(name: 'created_at') required this.createdAt, @JsonKey(name: 'updated_at') required this.updatedAt});
  factory _VaultDto.fromJson(Map<String, dynamic> json) => _$VaultDtoFromJson(json);

@override final  String id;
@override@JsonKey(name: 'user_id') final  int userId;
@override final  String name;
@override@JsonKey(name: 'size_bytes') final  int sizeBytes;
@override@JsonKey(name: 'content_sha256') final  String contentSha256;
@override final  int version;
@override@JsonKey(name: 'created_at') final  String createdAt;
@override@JsonKey(name: 'updated_at') final  String updatedAt;

/// Create a copy of VaultDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VaultDtoCopyWith<_VaultDto> get copyWith => __$VaultDtoCopyWithImpl<_VaultDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VaultDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VaultDto&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.contentSha256, contentSha256) || other.contentSha256 == contentSha256)&&(identical(other.version, version) || other.version == version)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,name,sizeBytes,contentSha256,version,createdAt,updatedAt);

@override
String toString() {
  return 'VaultDto(id: $id, userId: $userId, name: $name, sizeBytes: $sizeBytes, contentSha256: $contentSha256, version: $version, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$VaultDtoCopyWith<$Res> implements $VaultDtoCopyWith<$Res> {
  factory _$VaultDtoCopyWith(_VaultDto value, $Res Function(_VaultDto) _then) = __$VaultDtoCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'user_id') int userId, String name,@JsonKey(name: 'size_bytes') int sizeBytes,@JsonKey(name: 'content_sha256') String contentSha256, int version,@JsonKey(name: 'created_at') String createdAt,@JsonKey(name: 'updated_at') String updatedAt
});




}
/// @nodoc
class __$VaultDtoCopyWithImpl<$Res>
    implements _$VaultDtoCopyWith<$Res> {
  __$VaultDtoCopyWithImpl(this._self, this._then);

  final _VaultDto _self;
  final $Res Function(_VaultDto) _then;

/// Create a copy of VaultDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? name = null,Object? sizeBytes = null,Object? contentSha256 = null,Object? version = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_VaultDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,contentSha256: null == contentSha256 ? _self.contentSha256 : contentSha256 // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
