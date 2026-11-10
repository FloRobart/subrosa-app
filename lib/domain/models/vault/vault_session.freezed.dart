// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'vault_session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$VaultSession {

 VaultStatus get status; VaultFileInfo? get file;/// Incremented after each modification of the open vault, so that the screens rebuild.
 int get revision;/// Name of the open database, shown in the header.
 String? get databaseName;
/// Create a copy of VaultSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VaultSessionCopyWith<VaultSession> get copyWith => _$VaultSessionCopyWithImpl<VaultSession>(this as VaultSession, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VaultSession&&(identical(other.status, status) || other.status == status)&&(identical(other.file, file) || other.file == file)&&(identical(other.revision, revision) || other.revision == revision)&&(identical(other.databaseName, databaseName) || other.databaseName == databaseName));
}


@override
int get hashCode => Object.hash(runtimeType,status,file,revision,databaseName);

@override
String toString() {
  return 'VaultSession(status: $status, file: $file, revision: $revision, databaseName: $databaseName)';
}


}

/// @nodoc
abstract mixin class $VaultSessionCopyWith<$Res>  {
  factory $VaultSessionCopyWith(VaultSession value, $Res Function(VaultSession) _then) = _$VaultSessionCopyWithImpl;
@useResult
$Res call({
 VaultStatus status, VaultFileInfo? file, int revision, String? databaseName
});


$VaultFileInfoCopyWith<$Res>? get file;

}
/// @nodoc
class _$VaultSessionCopyWithImpl<$Res>
    implements $VaultSessionCopyWith<$Res> {
  _$VaultSessionCopyWithImpl(this._self, this._then);

  final VaultSession _self;
  final $Res Function(VaultSession) _then;

/// Create a copy of VaultSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? file = freezed,Object? revision = null,Object? databaseName = freezed,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as VaultStatus,file: freezed == file ? _self.file : file // ignore: cast_nullable_to_non_nullable
as VaultFileInfo?,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,databaseName: freezed == databaseName ? _self.databaseName : databaseName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of VaultSession
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VaultFileInfoCopyWith<$Res>? get file {
    if (_self.file == null) {
    return null;
  }

  return $VaultFileInfoCopyWith<$Res>(_self.file!, (value) {
    return _then(_self.copyWith(file: value));
  });
}
}


/// Adds pattern-matching-related methods to [VaultSession].
extension VaultSessionPatterns on VaultSession {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VaultSession value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VaultSession() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VaultSession value)  $default,){
final _that = this;
switch (_that) {
case _VaultSession():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VaultSession value)?  $default,){
final _that = this;
switch (_that) {
case _VaultSession() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( VaultStatus status,  VaultFileInfo? file,  int revision,  String? databaseName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VaultSession() when $default != null:
return $default(_that.status,_that.file,_that.revision,_that.databaseName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( VaultStatus status,  VaultFileInfo? file,  int revision,  String? databaseName)  $default,) {final _that = this;
switch (_that) {
case _VaultSession():
return $default(_that.status,_that.file,_that.revision,_that.databaseName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( VaultStatus status,  VaultFileInfo? file,  int revision,  String? databaseName)?  $default,) {final _that = this;
switch (_that) {
case _VaultSession() when $default != null:
return $default(_that.status,_that.file,_that.revision,_that.databaseName);case _:
  return null;

}
}

}

/// @nodoc


class _VaultSession implements VaultSession {
  const _VaultSession({required this.status, this.file, this.revision = 0, this.databaseName});
  

@override final  VaultStatus status;
@override final  VaultFileInfo? file;
/// Incremented after each modification of the open vault, so that the screens rebuild.
@override@JsonKey() final  int revision;
/// Name of the open database, shown in the header.
@override final  String? databaseName;

/// Create a copy of VaultSession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VaultSessionCopyWith<_VaultSession> get copyWith => __$VaultSessionCopyWithImpl<_VaultSession>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VaultSession&&(identical(other.status, status) || other.status == status)&&(identical(other.file, file) || other.file == file)&&(identical(other.revision, revision) || other.revision == revision)&&(identical(other.databaseName, databaseName) || other.databaseName == databaseName));
}


@override
int get hashCode => Object.hash(runtimeType,status,file,revision,databaseName);

@override
String toString() {
  return 'VaultSession(status: $status, file: $file, revision: $revision, databaseName: $databaseName)';
}


}

/// @nodoc
abstract mixin class _$VaultSessionCopyWith<$Res> implements $VaultSessionCopyWith<$Res> {
  factory _$VaultSessionCopyWith(_VaultSession value, $Res Function(_VaultSession) _then) = __$VaultSessionCopyWithImpl;
@override @useResult
$Res call({
 VaultStatus status, VaultFileInfo? file, int revision, String? databaseName
});


@override $VaultFileInfoCopyWith<$Res>? get file;

}
/// @nodoc
class __$VaultSessionCopyWithImpl<$Res>
    implements _$VaultSessionCopyWith<$Res> {
  __$VaultSessionCopyWithImpl(this._self, this._then);

  final _VaultSession _self;
  final $Res Function(_VaultSession) _then;

/// Create a copy of VaultSession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? file = freezed,Object? revision = null,Object? databaseName = freezed,}) {
  return _then(_VaultSession(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as VaultStatus,file: freezed == file ? _self.file : file // ignore: cast_nullable_to_non_nullable
as VaultFileInfo?,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,databaseName: freezed == databaseName ? _self.databaseName : databaseName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of VaultSession
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VaultFileInfoCopyWith<$Res>? get file {
    if (_self.file == null) {
    return null;
  }

  return $VaultFileInfoCopyWith<$Res>(_self.file!, (value) {
    return _then(_self.copyWith(file: value));
  });
}
}

// dart format on
