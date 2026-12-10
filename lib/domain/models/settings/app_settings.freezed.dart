// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppSettings {

/// Delay before locking once the application goes to the background, see [Constantes].
 int get lockAfterBackgroundSeconds;/// Delay before locking without any interaction, see [Constantes].
 int get lockAfterInactivitySeconds;/// Delay before a copied secret is removed from the clipboard, 0 to keep it.
 int get clipboardClearSeconds; bool get biometricUnlockEnabled;/// Hides the application in the recent apps and forbids screenshots (Android).
 bool get screenProtectionEnabled; bool get syncEnabled;/// True once the user answered the proposal of the synchronisation shown at the top
/// of the vault, or turned the synchronisation on: the proposal is made only once.
 bool get syncProposalAnswered;/// True once the user logged out, or chose to stay logged out after the session
/// ended by itself: the synchronisation waits for the next login without asking
/// for it. A session that ends by itself (token expired, or refused by the server)
/// leaves it false, so that the vault asks the user to log in again.
 bool get syncPausedByLogout;/// Shows the icon of the website of each account instead of the first letter of its
/// title. Off until the user turns it on: each icon is asked to the website itself.
 bool get websiteIconsEnabled;/// True once the user answered the proposal of the icons of the websites shown at
/// the top of the vault, or turned them on or off in the settings.
 bool get websiteIconsProposalAnswered;
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppSettingsCopyWith<AppSettings> get copyWith => _$AppSettingsCopyWithImpl<AppSettings>(this as AppSettings, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppSettings&&(identical(other.lockAfterBackgroundSeconds, lockAfterBackgroundSeconds) || other.lockAfterBackgroundSeconds == lockAfterBackgroundSeconds)&&(identical(other.lockAfterInactivitySeconds, lockAfterInactivitySeconds) || other.lockAfterInactivitySeconds == lockAfterInactivitySeconds)&&(identical(other.clipboardClearSeconds, clipboardClearSeconds) || other.clipboardClearSeconds == clipboardClearSeconds)&&(identical(other.biometricUnlockEnabled, biometricUnlockEnabled) || other.biometricUnlockEnabled == biometricUnlockEnabled)&&(identical(other.screenProtectionEnabled, screenProtectionEnabled) || other.screenProtectionEnabled == screenProtectionEnabled)&&(identical(other.syncEnabled, syncEnabled) || other.syncEnabled == syncEnabled)&&(identical(other.syncProposalAnswered, syncProposalAnswered) || other.syncProposalAnswered == syncProposalAnswered)&&(identical(other.syncPausedByLogout, syncPausedByLogout) || other.syncPausedByLogout == syncPausedByLogout)&&(identical(other.websiteIconsEnabled, websiteIconsEnabled) || other.websiteIconsEnabled == websiteIconsEnabled)&&(identical(other.websiteIconsProposalAnswered, websiteIconsProposalAnswered) || other.websiteIconsProposalAnswered == websiteIconsProposalAnswered));
}


@override
int get hashCode => Object.hash(runtimeType,lockAfterBackgroundSeconds,lockAfterInactivitySeconds,clipboardClearSeconds,biometricUnlockEnabled,screenProtectionEnabled,syncEnabled,syncProposalAnswered,syncPausedByLogout,websiteIconsEnabled,websiteIconsProposalAnswered);

@override
String toString() {
  return 'AppSettings(lockAfterBackgroundSeconds: $lockAfterBackgroundSeconds, lockAfterInactivitySeconds: $lockAfterInactivitySeconds, clipboardClearSeconds: $clipboardClearSeconds, biometricUnlockEnabled: $biometricUnlockEnabled, screenProtectionEnabled: $screenProtectionEnabled, syncEnabled: $syncEnabled, syncProposalAnswered: $syncProposalAnswered, syncPausedByLogout: $syncPausedByLogout, websiteIconsEnabled: $websiteIconsEnabled, websiteIconsProposalAnswered: $websiteIconsProposalAnswered)';
}


}

/// @nodoc
abstract mixin class $AppSettingsCopyWith<$Res>  {
  factory $AppSettingsCopyWith(AppSettings value, $Res Function(AppSettings) _then) = _$AppSettingsCopyWithImpl;
@useResult
$Res call({
 int lockAfterBackgroundSeconds, int lockAfterInactivitySeconds, int clipboardClearSeconds, bool biometricUnlockEnabled, bool screenProtectionEnabled, bool syncEnabled, bool syncProposalAnswered, bool syncPausedByLogout, bool websiteIconsEnabled, bool websiteIconsProposalAnswered
});




}
/// @nodoc
class _$AppSettingsCopyWithImpl<$Res>
    implements $AppSettingsCopyWith<$Res> {
  _$AppSettingsCopyWithImpl(this._self, this._then);

  final AppSettings _self;
  final $Res Function(AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? lockAfterBackgroundSeconds = null,Object? lockAfterInactivitySeconds = null,Object? clipboardClearSeconds = null,Object? biometricUnlockEnabled = null,Object? screenProtectionEnabled = null,Object? syncEnabled = null,Object? syncProposalAnswered = null,Object? syncPausedByLogout = null,Object? websiteIconsEnabled = null,Object? websiteIconsProposalAnswered = null,}) {
  return _then(_self.copyWith(
lockAfterBackgroundSeconds: null == lockAfterBackgroundSeconds ? _self.lockAfterBackgroundSeconds : lockAfterBackgroundSeconds // ignore: cast_nullable_to_non_nullable
as int,lockAfterInactivitySeconds: null == lockAfterInactivitySeconds ? _self.lockAfterInactivitySeconds : lockAfterInactivitySeconds // ignore: cast_nullable_to_non_nullable
as int,clipboardClearSeconds: null == clipboardClearSeconds ? _self.clipboardClearSeconds : clipboardClearSeconds // ignore: cast_nullable_to_non_nullable
as int,biometricUnlockEnabled: null == biometricUnlockEnabled ? _self.biometricUnlockEnabled : biometricUnlockEnabled // ignore: cast_nullable_to_non_nullable
as bool,screenProtectionEnabled: null == screenProtectionEnabled ? _self.screenProtectionEnabled : screenProtectionEnabled // ignore: cast_nullable_to_non_nullable
as bool,syncEnabled: null == syncEnabled ? _self.syncEnabled : syncEnabled // ignore: cast_nullable_to_non_nullable
as bool,syncProposalAnswered: null == syncProposalAnswered ? _self.syncProposalAnswered : syncProposalAnswered // ignore: cast_nullable_to_non_nullable
as bool,syncPausedByLogout: null == syncPausedByLogout ? _self.syncPausedByLogout : syncPausedByLogout // ignore: cast_nullable_to_non_nullable
as bool,websiteIconsEnabled: null == websiteIconsEnabled ? _self.websiteIconsEnabled : websiteIconsEnabled // ignore: cast_nullable_to_non_nullable
as bool,websiteIconsProposalAnswered: null == websiteIconsProposalAnswered ? _self.websiteIconsProposalAnswered : websiteIconsProposalAnswered // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [AppSettings].
extension AppSettingsPatterns on AppSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppSettings value)  $default,){
final _that = this;
switch (_that) {
case _AppSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppSettings value)?  $default,){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int lockAfterBackgroundSeconds,  int lockAfterInactivitySeconds,  int clipboardClearSeconds,  bool biometricUnlockEnabled,  bool screenProtectionEnabled,  bool syncEnabled,  bool syncProposalAnswered,  bool syncPausedByLogout,  bool websiteIconsEnabled,  bool websiteIconsProposalAnswered)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.lockAfterBackgroundSeconds,_that.lockAfterInactivitySeconds,_that.clipboardClearSeconds,_that.biometricUnlockEnabled,_that.screenProtectionEnabled,_that.syncEnabled,_that.syncProposalAnswered,_that.syncPausedByLogout,_that.websiteIconsEnabled,_that.websiteIconsProposalAnswered);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int lockAfterBackgroundSeconds,  int lockAfterInactivitySeconds,  int clipboardClearSeconds,  bool biometricUnlockEnabled,  bool screenProtectionEnabled,  bool syncEnabled,  bool syncProposalAnswered,  bool syncPausedByLogout,  bool websiteIconsEnabled,  bool websiteIconsProposalAnswered)  $default,) {final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that.lockAfterBackgroundSeconds,_that.lockAfterInactivitySeconds,_that.clipboardClearSeconds,_that.biometricUnlockEnabled,_that.screenProtectionEnabled,_that.syncEnabled,_that.syncProposalAnswered,_that.syncPausedByLogout,_that.websiteIconsEnabled,_that.websiteIconsProposalAnswered);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int lockAfterBackgroundSeconds,  int lockAfterInactivitySeconds,  int clipboardClearSeconds,  bool biometricUnlockEnabled,  bool screenProtectionEnabled,  bool syncEnabled,  bool syncProposalAnswered,  bool syncPausedByLogout,  bool websiteIconsEnabled,  bool websiteIconsProposalAnswered)?  $default,) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.lockAfterBackgroundSeconds,_that.lockAfterInactivitySeconds,_that.clipboardClearSeconds,_that.biometricUnlockEnabled,_that.screenProtectionEnabled,_that.syncEnabled,_that.syncProposalAnswered,_that.syncPausedByLogout,_that.websiteIconsEnabled,_that.websiteIconsProposalAnswered);case _:
  return null;

}
}

}

/// @nodoc


class _AppSettings implements AppSettings {
  const _AppSettings({this.lockAfterBackgroundSeconds = Constantes.defaultLockAfterBackgroundSeconds, this.lockAfterInactivitySeconds = Constantes.defaultLockAfterInactivitySeconds, this.clipboardClearSeconds = Constantes.defaultClipboardClearSeconds, this.biometricUnlockEnabled = false, this.screenProtectionEnabled = true, this.syncEnabled = false, this.syncProposalAnswered = false, this.syncPausedByLogout = false, this.websiteIconsEnabled = false, this.websiteIconsProposalAnswered = false});
  

/// Delay before locking once the application goes to the background, see [Constantes].
@override@JsonKey() final  int lockAfterBackgroundSeconds;
/// Delay before locking without any interaction, see [Constantes].
@override@JsonKey() final  int lockAfterInactivitySeconds;
/// Delay before a copied secret is removed from the clipboard, 0 to keep it.
@override@JsonKey() final  int clipboardClearSeconds;
@override@JsonKey() final  bool biometricUnlockEnabled;
/// Hides the application in the recent apps and forbids screenshots (Android).
@override@JsonKey() final  bool screenProtectionEnabled;
@override@JsonKey() final  bool syncEnabled;
/// True once the user answered the proposal of the synchronisation shown at the top
/// of the vault, or turned the synchronisation on: the proposal is made only once.
@override@JsonKey() final  bool syncProposalAnswered;
/// True once the user logged out, or chose to stay logged out after the session
/// ended by itself: the synchronisation waits for the next login without asking
/// for it. A session that ends by itself (token expired, or refused by the server)
/// leaves it false, so that the vault asks the user to log in again.
@override@JsonKey() final  bool syncPausedByLogout;
/// Shows the icon of the website of each account instead of the first letter of its
/// title. Off until the user turns it on: each icon is asked to the website itself.
@override@JsonKey() final  bool websiteIconsEnabled;
/// True once the user answered the proposal of the icons of the websites shown at
/// the top of the vault, or turned them on or off in the settings.
@override@JsonKey() final  bool websiteIconsProposalAnswered;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppSettingsCopyWith<_AppSettings> get copyWith => __$AppSettingsCopyWithImpl<_AppSettings>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppSettings&&(identical(other.lockAfterBackgroundSeconds, lockAfterBackgroundSeconds) || other.lockAfterBackgroundSeconds == lockAfterBackgroundSeconds)&&(identical(other.lockAfterInactivitySeconds, lockAfterInactivitySeconds) || other.lockAfterInactivitySeconds == lockAfterInactivitySeconds)&&(identical(other.clipboardClearSeconds, clipboardClearSeconds) || other.clipboardClearSeconds == clipboardClearSeconds)&&(identical(other.biometricUnlockEnabled, biometricUnlockEnabled) || other.biometricUnlockEnabled == biometricUnlockEnabled)&&(identical(other.screenProtectionEnabled, screenProtectionEnabled) || other.screenProtectionEnabled == screenProtectionEnabled)&&(identical(other.syncEnabled, syncEnabled) || other.syncEnabled == syncEnabled)&&(identical(other.syncProposalAnswered, syncProposalAnswered) || other.syncProposalAnswered == syncProposalAnswered)&&(identical(other.syncPausedByLogout, syncPausedByLogout) || other.syncPausedByLogout == syncPausedByLogout)&&(identical(other.websiteIconsEnabled, websiteIconsEnabled) || other.websiteIconsEnabled == websiteIconsEnabled)&&(identical(other.websiteIconsProposalAnswered, websiteIconsProposalAnswered) || other.websiteIconsProposalAnswered == websiteIconsProposalAnswered));
}


@override
int get hashCode => Object.hash(runtimeType,lockAfterBackgroundSeconds,lockAfterInactivitySeconds,clipboardClearSeconds,biometricUnlockEnabled,screenProtectionEnabled,syncEnabled,syncProposalAnswered,syncPausedByLogout,websiteIconsEnabled,websiteIconsProposalAnswered);

@override
String toString() {
  return 'AppSettings(lockAfterBackgroundSeconds: $lockAfterBackgroundSeconds, lockAfterInactivitySeconds: $lockAfterInactivitySeconds, clipboardClearSeconds: $clipboardClearSeconds, biometricUnlockEnabled: $biometricUnlockEnabled, screenProtectionEnabled: $screenProtectionEnabled, syncEnabled: $syncEnabled, syncProposalAnswered: $syncProposalAnswered, syncPausedByLogout: $syncPausedByLogout, websiteIconsEnabled: $websiteIconsEnabled, websiteIconsProposalAnswered: $websiteIconsProposalAnswered)';
}


}

/// @nodoc
abstract mixin class _$AppSettingsCopyWith<$Res> implements $AppSettingsCopyWith<$Res> {
  factory _$AppSettingsCopyWith(_AppSettings value, $Res Function(_AppSettings) _then) = __$AppSettingsCopyWithImpl;
@override @useResult
$Res call({
 int lockAfterBackgroundSeconds, int lockAfterInactivitySeconds, int clipboardClearSeconds, bool biometricUnlockEnabled, bool screenProtectionEnabled, bool syncEnabled, bool syncProposalAnswered, bool syncPausedByLogout, bool websiteIconsEnabled, bool websiteIconsProposalAnswered
});




}
/// @nodoc
class __$AppSettingsCopyWithImpl<$Res>
    implements _$AppSettingsCopyWith<$Res> {
  __$AppSettingsCopyWithImpl(this._self, this._then);

  final _AppSettings _self;
  final $Res Function(_AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? lockAfterBackgroundSeconds = null,Object? lockAfterInactivitySeconds = null,Object? clipboardClearSeconds = null,Object? biometricUnlockEnabled = null,Object? screenProtectionEnabled = null,Object? syncEnabled = null,Object? syncProposalAnswered = null,Object? syncPausedByLogout = null,Object? websiteIconsEnabled = null,Object? websiteIconsProposalAnswered = null,}) {
  return _then(_AppSettings(
lockAfterBackgroundSeconds: null == lockAfterBackgroundSeconds ? _self.lockAfterBackgroundSeconds : lockAfterBackgroundSeconds // ignore: cast_nullable_to_non_nullable
as int,lockAfterInactivitySeconds: null == lockAfterInactivitySeconds ? _self.lockAfterInactivitySeconds : lockAfterInactivitySeconds // ignore: cast_nullable_to_non_nullable
as int,clipboardClearSeconds: null == clipboardClearSeconds ? _self.clipboardClearSeconds : clipboardClearSeconds // ignore: cast_nullable_to_non_nullable
as int,biometricUnlockEnabled: null == biometricUnlockEnabled ? _self.biometricUnlockEnabled : biometricUnlockEnabled // ignore: cast_nullable_to_non_nullable
as bool,screenProtectionEnabled: null == screenProtectionEnabled ? _self.screenProtectionEnabled : screenProtectionEnabled // ignore: cast_nullable_to_non_nullable
as bool,syncEnabled: null == syncEnabled ? _self.syncEnabled : syncEnabled // ignore: cast_nullable_to_non_nullable
as bool,syncProposalAnswered: null == syncProposalAnswered ? _self.syncProposalAnswered : syncProposalAnswered // ignore: cast_nullable_to_non_nullable
as bool,syncPausedByLogout: null == syncPausedByLogout ? _self.syncPausedByLogout : syncPausedByLogout // ignore: cast_nullable_to_non_nullable
as bool,websiteIconsEnabled: null == websiteIconsEnabled ? _self.websiteIconsEnabled : websiteIconsEnabled // ignore: cast_nullable_to_non_nullable
as bool,websiteIconsProposalAnswered: null == websiteIconsProposalAnswered ? _self.websiteIconsProposalAnswered : websiteIconsProposalAnswered // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
