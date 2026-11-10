// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'vault_security_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$VaultSecuritySettings {

 KeyDerivationKind get keyDerivation;/* Argon2 parameters */
 int get memoryMebibytes; int get iterations; int get parallelism;/* AES-KDF parameter */
 int get aesKdfRounds; VaultCipher get cipher;
/// Create a copy of VaultSecuritySettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VaultSecuritySettingsCopyWith<VaultSecuritySettings> get copyWith => _$VaultSecuritySettingsCopyWithImpl<VaultSecuritySettings>(this as VaultSecuritySettings, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VaultSecuritySettings&&(identical(other.keyDerivation, keyDerivation) || other.keyDerivation == keyDerivation)&&(identical(other.memoryMebibytes, memoryMebibytes) || other.memoryMebibytes == memoryMebibytes)&&(identical(other.iterations, iterations) || other.iterations == iterations)&&(identical(other.parallelism, parallelism) || other.parallelism == parallelism)&&(identical(other.aesKdfRounds, aesKdfRounds) || other.aesKdfRounds == aesKdfRounds)&&(identical(other.cipher, cipher) || other.cipher == cipher));
}


@override
int get hashCode => Object.hash(runtimeType,keyDerivation,memoryMebibytes,iterations,parallelism,aesKdfRounds,cipher);

@override
String toString() {
  return 'VaultSecuritySettings(keyDerivation: $keyDerivation, memoryMebibytes: $memoryMebibytes, iterations: $iterations, parallelism: $parallelism, aesKdfRounds: $aesKdfRounds, cipher: $cipher)';
}


}

/// @nodoc
abstract mixin class $VaultSecuritySettingsCopyWith<$Res>  {
  factory $VaultSecuritySettingsCopyWith(VaultSecuritySettings value, $Res Function(VaultSecuritySettings) _then) = _$VaultSecuritySettingsCopyWithImpl;
@useResult
$Res call({
 KeyDerivationKind keyDerivation, int memoryMebibytes, int iterations, int parallelism, int aesKdfRounds, VaultCipher cipher
});




}
/// @nodoc
class _$VaultSecuritySettingsCopyWithImpl<$Res>
    implements $VaultSecuritySettingsCopyWith<$Res> {
  _$VaultSecuritySettingsCopyWithImpl(this._self, this._then);

  final VaultSecuritySettings _self;
  final $Res Function(VaultSecuritySettings) _then;

/// Create a copy of VaultSecuritySettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? keyDerivation = null,Object? memoryMebibytes = null,Object? iterations = null,Object? parallelism = null,Object? aesKdfRounds = null,Object? cipher = null,}) {
  return _then(_self.copyWith(
keyDerivation: null == keyDerivation ? _self.keyDerivation : keyDerivation // ignore: cast_nullable_to_non_nullable
as KeyDerivationKind,memoryMebibytes: null == memoryMebibytes ? _self.memoryMebibytes : memoryMebibytes // ignore: cast_nullable_to_non_nullable
as int,iterations: null == iterations ? _self.iterations : iterations // ignore: cast_nullable_to_non_nullable
as int,parallelism: null == parallelism ? _self.parallelism : parallelism // ignore: cast_nullable_to_non_nullable
as int,aesKdfRounds: null == aesKdfRounds ? _self.aesKdfRounds : aesKdfRounds // ignore: cast_nullable_to_non_nullable
as int,cipher: null == cipher ? _self.cipher : cipher // ignore: cast_nullable_to_non_nullable
as VaultCipher,
  ));
}

}


/// Adds pattern-matching-related methods to [VaultSecuritySettings].
extension VaultSecuritySettingsPatterns on VaultSecuritySettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VaultSecuritySettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VaultSecuritySettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VaultSecuritySettings value)  $default,){
final _that = this;
switch (_that) {
case _VaultSecuritySettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VaultSecuritySettings value)?  $default,){
final _that = this;
switch (_that) {
case _VaultSecuritySettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( KeyDerivationKind keyDerivation,  int memoryMebibytes,  int iterations,  int parallelism,  int aesKdfRounds,  VaultCipher cipher)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VaultSecuritySettings() when $default != null:
return $default(_that.keyDerivation,_that.memoryMebibytes,_that.iterations,_that.parallelism,_that.aesKdfRounds,_that.cipher);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( KeyDerivationKind keyDerivation,  int memoryMebibytes,  int iterations,  int parallelism,  int aesKdfRounds,  VaultCipher cipher)  $default,) {final _that = this;
switch (_that) {
case _VaultSecuritySettings():
return $default(_that.keyDerivation,_that.memoryMebibytes,_that.iterations,_that.parallelism,_that.aesKdfRounds,_that.cipher);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( KeyDerivationKind keyDerivation,  int memoryMebibytes,  int iterations,  int parallelism,  int aesKdfRounds,  VaultCipher cipher)?  $default,) {final _that = this;
switch (_that) {
case _VaultSecuritySettings() when $default != null:
return $default(_that.keyDerivation,_that.memoryMebibytes,_that.iterations,_that.parallelism,_that.aesKdfRounds,_that.cipher);case _:
  return null;

}
}

}

/// @nodoc


class _VaultSecuritySettings implements VaultSecuritySettings {
  const _VaultSecuritySettings({this.keyDerivation = KeyDerivationKind.argon2id, this.memoryMebibytes = Constantes.defaultKdfMemoryMebibytes, this.iterations = Constantes.defaultKdfIterations, this.parallelism = Constantes.defaultKdfParallelism, this.aesKdfRounds = Constantes.defaultAesKdfRounds, this.cipher = VaultCipher.aes256});
  

@override@JsonKey() final  KeyDerivationKind keyDerivation;
/* Argon2 parameters */
@override@JsonKey() final  int memoryMebibytes;
@override@JsonKey() final  int iterations;
@override@JsonKey() final  int parallelism;
/* AES-KDF parameter */
@override@JsonKey() final  int aesKdfRounds;
@override@JsonKey() final  VaultCipher cipher;

/// Create a copy of VaultSecuritySettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VaultSecuritySettingsCopyWith<_VaultSecuritySettings> get copyWith => __$VaultSecuritySettingsCopyWithImpl<_VaultSecuritySettings>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VaultSecuritySettings&&(identical(other.keyDerivation, keyDerivation) || other.keyDerivation == keyDerivation)&&(identical(other.memoryMebibytes, memoryMebibytes) || other.memoryMebibytes == memoryMebibytes)&&(identical(other.iterations, iterations) || other.iterations == iterations)&&(identical(other.parallelism, parallelism) || other.parallelism == parallelism)&&(identical(other.aesKdfRounds, aesKdfRounds) || other.aesKdfRounds == aesKdfRounds)&&(identical(other.cipher, cipher) || other.cipher == cipher));
}


@override
int get hashCode => Object.hash(runtimeType,keyDerivation,memoryMebibytes,iterations,parallelism,aesKdfRounds,cipher);

@override
String toString() {
  return 'VaultSecuritySettings(keyDerivation: $keyDerivation, memoryMebibytes: $memoryMebibytes, iterations: $iterations, parallelism: $parallelism, aesKdfRounds: $aesKdfRounds, cipher: $cipher)';
}


}

/// @nodoc
abstract mixin class _$VaultSecuritySettingsCopyWith<$Res> implements $VaultSecuritySettingsCopyWith<$Res> {
  factory _$VaultSecuritySettingsCopyWith(_VaultSecuritySettings value, $Res Function(_VaultSecuritySettings) _then) = __$VaultSecuritySettingsCopyWithImpl;
@override @useResult
$Res call({
 KeyDerivationKind keyDerivation, int memoryMebibytes, int iterations, int parallelism, int aesKdfRounds, VaultCipher cipher
});




}
/// @nodoc
class __$VaultSecuritySettingsCopyWithImpl<$Res>
    implements _$VaultSecuritySettingsCopyWith<$Res> {
  __$VaultSecuritySettingsCopyWithImpl(this._self, this._then);

  final _VaultSecuritySettings _self;
  final $Res Function(_VaultSecuritySettings) _then;

/// Create a copy of VaultSecuritySettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? keyDerivation = null,Object? memoryMebibytes = null,Object? iterations = null,Object? parallelism = null,Object? aesKdfRounds = null,Object? cipher = null,}) {
  return _then(_VaultSecuritySettings(
keyDerivation: null == keyDerivation ? _self.keyDerivation : keyDerivation // ignore: cast_nullable_to_non_nullable
as KeyDerivationKind,memoryMebibytes: null == memoryMebibytes ? _self.memoryMebibytes : memoryMebibytes // ignore: cast_nullable_to_non_nullable
as int,iterations: null == iterations ? _self.iterations : iterations // ignore: cast_nullable_to_non_nullable
as int,parallelism: null == parallelism ? _self.parallelism : parallelism // ignore: cast_nullable_to_non_nullable
as int,aesKdfRounds: null == aesKdfRounds ? _self.aesKdfRounds : aesKdfRounds // ignore: cast_nullable_to_non_nullable
as int,cipher: null == cipher ? _self.cipher : cipher // ignore: cast_nullable_to_non_nullable
as VaultCipher,
  ));
}


}

// dart format on
