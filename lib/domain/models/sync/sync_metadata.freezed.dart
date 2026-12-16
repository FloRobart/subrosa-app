// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sync_metadata.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SyncMetadata {

/// Id of the vault on the server, null until the first synchronisation.
 String? get remoteVaultId;/// Version of the server the device last synchronised with.
 int? get lastVersion;/// SHA-256 of the envelope of [lastVersion], computed on this device: the bytes the
/// server must still hold for the device to send its changes over them without a
/// merge. Unlike the version, it never names two different contents, even once the
/// server was restored from a backup. Null until the first synchronisation, and for
/// a link remembered before this field existed: the next synchronisation merges.
 String? get lastContentSha256; DateTime? get lastSyncAt;/// True when a local change has not been sent to the server yet.
 bool get hasLocalChanges;/// Salt of the key of the envelope sent to the server, base64. Kept so that every
/// session of this device seals with the same salt and the other devices never
/// derive a new key. Null until the first synchronisation.
 String? get envelopeSalt;/// Uuid of the root folder of the local vault linked to [remoteVaultId]: another
/// vault opened on this device is never sent over the remote one. Null until the
/// first synchronisation.
 String? get localVaultUuid;
/// Create a copy of SyncMetadata
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncMetadataCopyWith<SyncMetadata> get copyWith => _$SyncMetadataCopyWithImpl<SyncMetadata>(this as SyncMetadata, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncMetadata&&(identical(other.remoteVaultId, remoteVaultId) || other.remoteVaultId == remoteVaultId)&&(identical(other.lastVersion, lastVersion) || other.lastVersion == lastVersion)&&(identical(other.lastContentSha256, lastContentSha256) || other.lastContentSha256 == lastContentSha256)&&(identical(other.lastSyncAt, lastSyncAt) || other.lastSyncAt == lastSyncAt)&&(identical(other.hasLocalChanges, hasLocalChanges) || other.hasLocalChanges == hasLocalChanges)&&(identical(other.envelopeSalt, envelopeSalt) || other.envelopeSalt == envelopeSalt)&&(identical(other.localVaultUuid, localVaultUuid) || other.localVaultUuid == localVaultUuid));
}


@override
int get hashCode => Object.hash(runtimeType,remoteVaultId,lastVersion,lastContentSha256,lastSyncAt,hasLocalChanges,envelopeSalt,localVaultUuid);

@override
String toString() {
  return 'SyncMetadata(remoteVaultId: $remoteVaultId, lastVersion: $lastVersion, lastContentSha256: $lastContentSha256, lastSyncAt: $lastSyncAt, hasLocalChanges: $hasLocalChanges, envelopeSalt: $envelopeSalt, localVaultUuid: $localVaultUuid)';
}


}

/// @nodoc
abstract mixin class $SyncMetadataCopyWith<$Res>  {
  factory $SyncMetadataCopyWith(SyncMetadata value, $Res Function(SyncMetadata) _then) = _$SyncMetadataCopyWithImpl;
@useResult
$Res call({
 String? remoteVaultId, int? lastVersion, String? lastContentSha256, DateTime? lastSyncAt, bool hasLocalChanges, String? envelopeSalt, String? localVaultUuid
});




}
/// @nodoc
class _$SyncMetadataCopyWithImpl<$Res>
    implements $SyncMetadataCopyWith<$Res> {
  _$SyncMetadataCopyWithImpl(this._self, this._then);

  final SyncMetadata _self;
  final $Res Function(SyncMetadata) _then;

/// Create a copy of SyncMetadata
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? remoteVaultId = freezed,Object? lastVersion = freezed,Object? lastContentSha256 = freezed,Object? lastSyncAt = freezed,Object? hasLocalChanges = null,Object? envelopeSalt = freezed,Object? localVaultUuid = freezed,}) {
  return _then(_self.copyWith(
remoteVaultId: freezed == remoteVaultId ? _self.remoteVaultId : remoteVaultId // ignore: cast_nullable_to_non_nullable
as String?,lastVersion: freezed == lastVersion ? _self.lastVersion : lastVersion // ignore: cast_nullable_to_non_nullable
as int?,lastContentSha256: freezed == lastContentSha256 ? _self.lastContentSha256 : lastContentSha256 // ignore: cast_nullable_to_non_nullable
as String?,lastSyncAt: freezed == lastSyncAt ? _self.lastSyncAt : lastSyncAt // ignore: cast_nullable_to_non_nullable
as DateTime?,hasLocalChanges: null == hasLocalChanges ? _self.hasLocalChanges : hasLocalChanges // ignore: cast_nullable_to_non_nullable
as bool,envelopeSalt: freezed == envelopeSalt ? _self.envelopeSalt : envelopeSalt // ignore: cast_nullable_to_non_nullable
as String?,localVaultUuid: freezed == localVaultUuid ? _self.localVaultUuid : localVaultUuid // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SyncMetadata].
extension SyncMetadataPatterns on SyncMetadata {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SyncMetadata value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SyncMetadata() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SyncMetadata value)  $default,){
final _that = this;
switch (_that) {
case _SyncMetadata():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SyncMetadata value)?  $default,){
final _that = this;
switch (_that) {
case _SyncMetadata() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? remoteVaultId,  int? lastVersion,  String? lastContentSha256,  DateTime? lastSyncAt,  bool hasLocalChanges,  String? envelopeSalt,  String? localVaultUuid)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SyncMetadata() when $default != null:
return $default(_that.remoteVaultId,_that.lastVersion,_that.lastContentSha256,_that.lastSyncAt,_that.hasLocalChanges,_that.envelopeSalt,_that.localVaultUuid);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? remoteVaultId,  int? lastVersion,  String? lastContentSha256,  DateTime? lastSyncAt,  bool hasLocalChanges,  String? envelopeSalt,  String? localVaultUuid)  $default,) {final _that = this;
switch (_that) {
case _SyncMetadata():
return $default(_that.remoteVaultId,_that.lastVersion,_that.lastContentSha256,_that.lastSyncAt,_that.hasLocalChanges,_that.envelopeSalt,_that.localVaultUuid);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? remoteVaultId,  int? lastVersion,  String? lastContentSha256,  DateTime? lastSyncAt,  bool hasLocalChanges,  String? envelopeSalt,  String? localVaultUuid)?  $default,) {final _that = this;
switch (_that) {
case _SyncMetadata() when $default != null:
return $default(_that.remoteVaultId,_that.lastVersion,_that.lastContentSha256,_that.lastSyncAt,_that.hasLocalChanges,_that.envelopeSalt,_that.localVaultUuid);case _:
  return null;

}
}

}

/// @nodoc


class _SyncMetadata extends SyncMetadata {
  const _SyncMetadata({this.remoteVaultId, this.lastVersion, this.lastContentSha256, this.lastSyncAt, this.hasLocalChanges = false, this.envelopeSalt, this.localVaultUuid}): super._();
  

/// Id of the vault on the server, null until the first synchronisation.
@override final  String? remoteVaultId;
/// Version of the server the device last synchronised with.
@override final  int? lastVersion;
/// SHA-256 of the envelope of [lastVersion], computed on this device: the bytes the
/// server must still hold for the device to send its changes over them without a
/// merge. Unlike the version, it never names two different contents, even once the
/// server was restored from a backup. Null until the first synchronisation, and for
/// a link remembered before this field existed: the next synchronisation merges.
@override final  String? lastContentSha256;
@override final  DateTime? lastSyncAt;
/// True when a local change has not been sent to the server yet.
@override@JsonKey() final  bool hasLocalChanges;
/// Salt of the key of the envelope sent to the server, base64. Kept so that every
/// session of this device seals with the same salt and the other devices never
/// derive a new key. Null until the first synchronisation.
@override final  String? envelopeSalt;
/// Uuid of the root folder of the local vault linked to [remoteVaultId]: another
/// vault opened on this device is never sent over the remote one. Null until the
/// first synchronisation.
@override final  String? localVaultUuid;

/// Create a copy of SyncMetadata
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SyncMetadataCopyWith<_SyncMetadata> get copyWith => __$SyncMetadataCopyWithImpl<_SyncMetadata>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SyncMetadata&&(identical(other.remoteVaultId, remoteVaultId) || other.remoteVaultId == remoteVaultId)&&(identical(other.lastVersion, lastVersion) || other.lastVersion == lastVersion)&&(identical(other.lastContentSha256, lastContentSha256) || other.lastContentSha256 == lastContentSha256)&&(identical(other.lastSyncAt, lastSyncAt) || other.lastSyncAt == lastSyncAt)&&(identical(other.hasLocalChanges, hasLocalChanges) || other.hasLocalChanges == hasLocalChanges)&&(identical(other.envelopeSalt, envelopeSalt) || other.envelopeSalt == envelopeSalt)&&(identical(other.localVaultUuid, localVaultUuid) || other.localVaultUuid == localVaultUuid));
}


@override
int get hashCode => Object.hash(runtimeType,remoteVaultId,lastVersion,lastContentSha256,lastSyncAt,hasLocalChanges,envelopeSalt,localVaultUuid);

@override
String toString() {
  return 'SyncMetadata(remoteVaultId: $remoteVaultId, lastVersion: $lastVersion, lastContentSha256: $lastContentSha256, lastSyncAt: $lastSyncAt, hasLocalChanges: $hasLocalChanges, envelopeSalt: $envelopeSalt, localVaultUuid: $localVaultUuid)';
}


}

/// @nodoc
abstract mixin class _$SyncMetadataCopyWith<$Res> implements $SyncMetadataCopyWith<$Res> {
  factory _$SyncMetadataCopyWith(_SyncMetadata value, $Res Function(_SyncMetadata) _then) = __$SyncMetadataCopyWithImpl;
@override @useResult
$Res call({
 String? remoteVaultId, int? lastVersion, String? lastContentSha256, DateTime? lastSyncAt, bool hasLocalChanges, String? envelopeSalt, String? localVaultUuid
});




}
/// @nodoc
class __$SyncMetadataCopyWithImpl<$Res>
    implements _$SyncMetadataCopyWith<$Res> {
  __$SyncMetadataCopyWithImpl(this._self, this._then);

  final _SyncMetadata _self;
  final $Res Function(_SyncMetadata) _then;

/// Create a copy of SyncMetadata
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? remoteVaultId = freezed,Object? lastVersion = freezed,Object? lastContentSha256 = freezed,Object? lastSyncAt = freezed,Object? hasLocalChanges = null,Object? envelopeSalt = freezed,Object? localVaultUuid = freezed,}) {
  return _then(_SyncMetadata(
remoteVaultId: freezed == remoteVaultId ? _self.remoteVaultId : remoteVaultId // ignore: cast_nullable_to_non_nullable
as String?,lastVersion: freezed == lastVersion ? _self.lastVersion : lastVersion // ignore: cast_nullable_to_non_nullable
as int?,lastContentSha256: freezed == lastContentSha256 ? _self.lastContentSha256 : lastContentSha256 // ignore: cast_nullable_to_non_nullable
as String?,lastSyncAt: freezed == lastSyncAt ? _self.lastSyncAt : lastSyncAt // ignore: cast_nullable_to_non_nullable
as DateTime?,hasLocalChanges: null == hasLocalChanges ? _self.hasLocalChanges : hasLocalChanges // ignore: cast_nullable_to_non_nullable
as bool,envelopeSalt: freezed == envelopeSalt ? _self.envelopeSalt : envelopeSalt // ignore: cast_nullable_to_non_nullable
as String?,localVaultUuid: freezed == localVaultUuid ? _self.localVaultUuid : localVaultUuid // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
