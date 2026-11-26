// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'autofill_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AutofillRequest {

/// Package name of the application being filled, when known.
 String? get appId;/// True only when Android itself identified the application. Otherwise [appId] was
/// chosen by the application being filled, which can claim to be any other one.
 bool get appIdTrusted;/// Domain of the focused field, when the request comes from a website.
 String? get webDomain;/// Scheme of the page of the focused field, `http` or `https`, when the browser
/// tells it. A password filled in an `http` page travels in clear on the network.
 String? get webScheme;/// True when Android verified that the application owns the domain, or when the
/// application is one of the browsers known by the plugin (by its package name).
/// The only reason to believe [webDomain]: any application able to open a web link
/// counts as a "browser" for Android, and can claim any website.
 bool get webDomainVerified; bool get isWebOrigin;/// True when the plugin lists the application as a browser, by its package name or
/// because it opens any web link.
 bool get appIsBrowser;/// True when the application has the name of a browser but a signature that SubRosa
/// does not know and that the user never trusted: [webDomain] is not believed, and
/// the user may choose to trust this browser.
 bool get isUnrecognisedBrowser;/* Values typed by the user, present only for a save request */
 String? get saveUsername; String? get savePassword;
/// Create a copy of AutofillRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AutofillRequestCopyWith<AutofillRequest> get copyWith => _$AutofillRequestCopyWithImpl<AutofillRequest>(this as AutofillRequest, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AutofillRequest&&(identical(other.appId, appId) || other.appId == appId)&&(identical(other.appIdTrusted, appIdTrusted) || other.appIdTrusted == appIdTrusted)&&(identical(other.webDomain, webDomain) || other.webDomain == webDomain)&&(identical(other.webScheme, webScheme) || other.webScheme == webScheme)&&(identical(other.webDomainVerified, webDomainVerified) || other.webDomainVerified == webDomainVerified)&&(identical(other.isWebOrigin, isWebOrigin) || other.isWebOrigin == isWebOrigin)&&(identical(other.appIsBrowser, appIsBrowser) || other.appIsBrowser == appIsBrowser)&&(identical(other.isUnrecognisedBrowser, isUnrecognisedBrowser) || other.isUnrecognisedBrowser == isUnrecognisedBrowser)&&(identical(other.saveUsername, saveUsername) || other.saveUsername == saveUsername)&&(identical(other.savePassword, savePassword) || other.savePassword == savePassword));
}


@override
int get hashCode => Object.hash(runtimeType,appId,appIdTrusted,webDomain,webScheme,webDomainVerified,isWebOrigin,appIsBrowser,isUnrecognisedBrowser,saveUsername,savePassword);

@override
String toString() {
  return 'AutofillRequest(appId: $appId, appIdTrusted: $appIdTrusted, webDomain: $webDomain, webScheme: $webScheme, webDomainVerified: $webDomainVerified, isWebOrigin: $isWebOrigin, appIsBrowser: $appIsBrowser, isUnrecognisedBrowser: $isUnrecognisedBrowser, saveUsername: $saveUsername, savePassword: $savePassword)';
}


}

/// @nodoc
abstract mixin class $AutofillRequestCopyWith<$Res>  {
  factory $AutofillRequestCopyWith(AutofillRequest value, $Res Function(AutofillRequest) _then) = _$AutofillRequestCopyWithImpl;
@useResult
$Res call({
 String? appId, bool appIdTrusted, String? webDomain, String? webScheme, bool webDomainVerified, bool isWebOrigin, bool appIsBrowser, bool isUnrecognisedBrowser, String? saveUsername, String? savePassword
});




}
/// @nodoc
class _$AutofillRequestCopyWithImpl<$Res>
    implements $AutofillRequestCopyWith<$Res> {
  _$AutofillRequestCopyWithImpl(this._self, this._then);

  final AutofillRequest _self;
  final $Res Function(AutofillRequest) _then;

/// Create a copy of AutofillRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? appId = freezed,Object? appIdTrusted = null,Object? webDomain = freezed,Object? webScheme = freezed,Object? webDomainVerified = null,Object? isWebOrigin = null,Object? appIsBrowser = null,Object? isUnrecognisedBrowser = null,Object? saveUsername = freezed,Object? savePassword = freezed,}) {
  return _then(_self.copyWith(
appId: freezed == appId ? _self.appId : appId // ignore: cast_nullable_to_non_nullable
as String?,appIdTrusted: null == appIdTrusted ? _self.appIdTrusted : appIdTrusted // ignore: cast_nullable_to_non_nullable
as bool,webDomain: freezed == webDomain ? _self.webDomain : webDomain // ignore: cast_nullable_to_non_nullable
as String?,webScheme: freezed == webScheme ? _self.webScheme : webScheme // ignore: cast_nullable_to_non_nullable
as String?,webDomainVerified: null == webDomainVerified ? _self.webDomainVerified : webDomainVerified // ignore: cast_nullable_to_non_nullable
as bool,isWebOrigin: null == isWebOrigin ? _self.isWebOrigin : isWebOrigin // ignore: cast_nullable_to_non_nullable
as bool,appIsBrowser: null == appIsBrowser ? _self.appIsBrowser : appIsBrowser // ignore: cast_nullable_to_non_nullable
as bool,isUnrecognisedBrowser: null == isUnrecognisedBrowser ? _self.isUnrecognisedBrowser : isUnrecognisedBrowser // ignore: cast_nullable_to_non_nullable
as bool,saveUsername: freezed == saveUsername ? _self.saveUsername : saveUsername // ignore: cast_nullable_to_non_nullable
as String?,savePassword: freezed == savePassword ? _self.savePassword : savePassword // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AutofillRequest].
extension AutofillRequestPatterns on AutofillRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AutofillRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AutofillRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AutofillRequest value)  $default,){
final _that = this;
switch (_that) {
case _AutofillRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AutofillRequest value)?  $default,){
final _that = this;
switch (_that) {
case _AutofillRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? appId,  bool appIdTrusted,  String? webDomain,  String? webScheme,  bool webDomainVerified,  bool isWebOrigin,  bool appIsBrowser,  bool isUnrecognisedBrowser,  String? saveUsername,  String? savePassword)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AutofillRequest() when $default != null:
return $default(_that.appId,_that.appIdTrusted,_that.webDomain,_that.webScheme,_that.webDomainVerified,_that.isWebOrigin,_that.appIsBrowser,_that.isUnrecognisedBrowser,_that.saveUsername,_that.savePassword);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? appId,  bool appIdTrusted,  String? webDomain,  String? webScheme,  bool webDomainVerified,  bool isWebOrigin,  bool appIsBrowser,  bool isUnrecognisedBrowser,  String? saveUsername,  String? savePassword)  $default,) {final _that = this;
switch (_that) {
case _AutofillRequest():
return $default(_that.appId,_that.appIdTrusted,_that.webDomain,_that.webScheme,_that.webDomainVerified,_that.isWebOrigin,_that.appIsBrowser,_that.isUnrecognisedBrowser,_that.saveUsername,_that.savePassword);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? appId,  bool appIdTrusted,  String? webDomain,  String? webScheme,  bool webDomainVerified,  bool isWebOrigin,  bool appIsBrowser,  bool isUnrecognisedBrowser,  String? saveUsername,  String? savePassword)?  $default,) {final _that = this;
switch (_that) {
case _AutofillRequest() when $default != null:
return $default(_that.appId,_that.appIdTrusted,_that.webDomain,_that.webScheme,_that.webDomainVerified,_that.isWebOrigin,_that.appIsBrowser,_that.isUnrecognisedBrowser,_that.saveUsername,_that.savePassword);case _:
  return null;

}
}

}

/// @nodoc


class _AutofillRequest implements AutofillRequest {
  const _AutofillRequest({this.appId, required this.appIdTrusted, this.webDomain, this.webScheme, required this.webDomainVerified, required this.isWebOrigin, this.appIsBrowser = false, this.isUnrecognisedBrowser = false, this.saveUsername, this.savePassword});
  

/// Package name of the application being filled, when known.
@override final  String? appId;
/// True only when Android itself identified the application. Otherwise [appId] was
/// chosen by the application being filled, which can claim to be any other one.
@override final  bool appIdTrusted;
/// Domain of the focused field, when the request comes from a website.
@override final  String? webDomain;
/// Scheme of the page of the focused field, `http` or `https`, when the browser
/// tells it. A password filled in an `http` page travels in clear on the network.
@override final  String? webScheme;
/// True when Android verified that the application owns the domain, or when the
/// application is one of the browsers known by the plugin (by its package name).
/// The only reason to believe [webDomain]: any application able to open a web link
/// counts as a "browser" for Android, and can claim any website.
@override final  bool webDomainVerified;
@override final  bool isWebOrigin;
/// True when the plugin lists the application as a browser, by its package name or
/// because it opens any web link.
@override@JsonKey() final  bool appIsBrowser;
/// True when the application has the name of a browser but a signature that SubRosa
/// does not know and that the user never trusted: [webDomain] is not believed, and
/// the user may choose to trust this browser.
@override@JsonKey() final  bool isUnrecognisedBrowser;
/* Values typed by the user, present only for a save request */
@override final  String? saveUsername;
@override final  String? savePassword;

/// Create a copy of AutofillRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AutofillRequestCopyWith<_AutofillRequest> get copyWith => __$AutofillRequestCopyWithImpl<_AutofillRequest>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AutofillRequest&&(identical(other.appId, appId) || other.appId == appId)&&(identical(other.appIdTrusted, appIdTrusted) || other.appIdTrusted == appIdTrusted)&&(identical(other.webDomain, webDomain) || other.webDomain == webDomain)&&(identical(other.webScheme, webScheme) || other.webScheme == webScheme)&&(identical(other.webDomainVerified, webDomainVerified) || other.webDomainVerified == webDomainVerified)&&(identical(other.isWebOrigin, isWebOrigin) || other.isWebOrigin == isWebOrigin)&&(identical(other.appIsBrowser, appIsBrowser) || other.appIsBrowser == appIsBrowser)&&(identical(other.isUnrecognisedBrowser, isUnrecognisedBrowser) || other.isUnrecognisedBrowser == isUnrecognisedBrowser)&&(identical(other.saveUsername, saveUsername) || other.saveUsername == saveUsername)&&(identical(other.savePassword, savePassword) || other.savePassword == savePassword));
}


@override
int get hashCode => Object.hash(runtimeType,appId,appIdTrusted,webDomain,webScheme,webDomainVerified,isWebOrigin,appIsBrowser,isUnrecognisedBrowser,saveUsername,savePassword);

@override
String toString() {
  return 'AutofillRequest(appId: $appId, appIdTrusted: $appIdTrusted, webDomain: $webDomain, webScheme: $webScheme, webDomainVerified: $webDomainVerified, isWebOrigin: $isWebOrigin, appIsBrowser: $appIsBrowser, isUnrecognisedBrowser: $isUnrecognisedBrowser, saveUsername: $saveUsername, savePassword: $savePassword)';
}


}

/// @nodoc
abstract mixin class _$AutofillRequestCopyWith<$Res> implements $AutofillRequestCopyWith<$Res> {
  factory _$AutofillRequestCopyWith(_AutofillRequest value, $Res Function(_AutofillRequest) _then) = __$AutofillRequestCopyWithImpl;
@override @useResult
$Res call({
 String? appId, bool appIdTrusted, String? webDomain, String? webScheme, bool webDomainVerified, bool isWebOrigin, bool appIsBrowser, bool isUnrecognisedBrowser, String? saveUsername, String? savePassword
});




}
/// @nodoc
class __$AutofillRequestCopyWithImpl<$Res>
    implements _$AutofillRequestCopyWith<$Res> {
  __$AutofillRequestCopyWithImpl(this._self, this._then);

  final _AutofillRequest _self;
  final $Res Function(_AutofillRequest) _then;

/// Create a copy of AutofillRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? appId = freezed,Object? appIdTrusted = null,Object? webDomain = freezed,Object? webScheme = freezed,Object? webDomainVerified = null,Object? isWebOrigin = null,Object? appIsBrowser = null,Object? isUnrecognisedBrowser = null,Object? saveUsername = freezed,Object? savePassword = freezed,}) {
  return _then(_AutofillRequest(
appId: freezed == appId ? _self.appId : appId // ignore: cast_nullable_to_non_nullable
as String?,appIdTrusted: null == appIdTrusted ? _self.appIdTrusted : appIdTrusted // ignore: cast_nullable_to_non_nullable
as bool,webDomain: freezed == webDomain ? _self.webDomain : webDomain // ignore: cast_nullable_to_non_nullable
as String?,webScheme: freezed == webScheme ? _self.webScheme : webScheme // ignore: cast_nullable_to_non_nullable
as String?,webDomainVerified: null == webDomainVerified ? _self.webDomainVerified : webDomainVerified // ignore: cast_nullable_to_non_nullable
as bool,isWebOrigin: null == isWebOrigin ? _self.isWebOrigin : isWebOrigin // ignore: cast_nullable_to_non_nullable
as bool,appIsBrowser: null == appIsBrowser ? _self.appIsBrowser : appIsBrowser // ignore: cast_nullable_to_non_nullable
as bool,isUnrecognisedBrowser: null == isUnrecognisedBrowser ? _self.isUnrecognisedBrowser : isUnrecognisedBrowser // ignore: cast_nullable_to_non_nullable
as bool,saveUsername: freezed == saveUsername ? _self.saveUsername : saveUsername // ignore: cast_nullable_to_non_nullable
as String?,savePassword: freezed == savePassword ? _self.savePassword : savePassword // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
