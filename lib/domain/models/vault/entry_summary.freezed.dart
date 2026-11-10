// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'entry_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EntrySummary {

 String get uuid; String get title; String get username; String get url;/// Android package of the application the account belongs to, read from a URL
/// `androidapp://...` or from the custom field `AndroidApp` (KeePassDX convention).
 String? get androidPackage; String get groupUuid; DateTime get lastModified;/// Index of the standard KeePass icon.
 int get iconIndex;/// When the account stops being valid (KeePass "Expires"), null when it never expires.
 DateTime? get expiresAt;
/// Create a copy of EntrySummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EntrySummaryCopyWith<EntrySummary> get copyWith => _$EntrySummaryCopyWithImpl<EntrySummary>(this as EntrySummary, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EntrySummary&&(identical(other.uuid, uuid) || other.uuid == uuid)&&(identical(other.title, title) || other.title == title)&&(identical(other.username, username) || other.username == username)&&(identical(other.url, url) || other.url == url)&&(identical(other.androidPackage, androidPackage) || other.androidPackage == androidPackage)&&(identical(other.groupUuid, groupUuid) || other.groupUuid == groupUuid)&&(identical(other.lastModified, lastModified) || other.lastModified == lastModified)&&(identical(other.iconIndex, iconIndex) || other.iconIndex == iconIndex)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}


@override
int get hashCode => Object.hash(runtimeType,uuid,title,username,url,androidPackage,groupUuid,lastModified,iconIndex,expiresAt);

@override
String toString() {
  return 'EntrySummary(uuid: $uuid, title: $title, username: $username, url: $url, androidPackage: $androidPackage, groupUuid: $groupUuid, lastModified: $lastModified, iconIndex: $iconIndex, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class $EntrySummaryCopyWith<$Res>  {
  factory $EntrySummaryCopyWith(EntrySummary value, $Res Function(EntrySummary) _then) = _$EntrySummaryCopyWithImpl;
@useResult
$Res call({
 String uuid, String title, String username, String url, String? androidPackage, String groupUuid, DateTime lastModified, int iconIndex, DateTime? expiresAt
});




}
/// @nodoc
class _$EntrySummaryCopyWithImpl<$Res>
    implements $EntrySummaryCopyWith<$Res> {
  _$EntrySummaryCopyWithImpl(this._self, this._then);

  final EntrySummary _self;
  final $Res Function(EntrySummary) _then;

/// Create a copy of EntrySummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? uuid = null,Object? title = null,Object? username = null,Object? url = null,Object? androidPackage = freezed,Object? groupUuid = null,Object? lastModified = null,Object? iconIndex = null,Object? expiresAt = freezed,}) {
  return _then(_self.copyWith(
uuid: null == uuid ? _self.uuid : uuid // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,androidPackage: freezed == androidPackage ? _self.androidPackage : androidPackage // ignore: cast_nullable_to_non_nullable
as String?,groupUuid: null == groupUuid ? _self.groupUuid : groupUuid // ignore: cast_nullable_to_non_nullable
as String,lastModified: null == lastModified ? _self.lastModified : lastModified // ignore: cast_nullable_to_non_nullable
as DateTime,iconIndex: null == iconIndex ? _self.iconIndex : iconIndex // ignore: cast_nullable_to_non_nullable
as int,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [EntrySummary].
extension EntrySummaryPatterns on EntrySummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EntrySummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EntrySummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EntrySummary value)  $default,){
final _that = this;
switch (_that) {
case _EntrySummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EntrySummary value)?  $default,){
final _that = this;
switch (_that) {
case _EntrySummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String uuid,  String title,  String username,  String url,  String? androidPackage,  String groupUuid,  DateTime lastModified,  int iconIndex,  DateTime? expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EntrySummary() when $default != null:
return $default(_that.uuid,_that.title,_that.username,_that.url,_that.androidPackage,_that.groupUuid,_that.lastModified,_that.iconIndex,_that.expiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String uuid,  String title,  String username,  String url,  String? androidPackage,  String groupUuid,  DateTime lastModified,  int iconIndex,  DateTime? expiresAt)  $default,) {final _that = this;
switch (_that) {
case _EntrySummary():
return $default(_that.uuid,_that.title,_that.username,_that.url,_that.androidPackage,_that.groupUuid,_that.lastModified,_that.iconIndex,_that.expiresAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String uuid,  String title,  String username,  String url,  String? androidPackage,  String groupUuid,  DateTime lastModified,  int iconIndex,  DateTime? expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _EntrySummary() when $default != null:
return $default(_that.uuid,_that.title,_that.username,_that.url,_that.androidPackage,_that.groupUuid,_that.lastModified,_that.iconIndex,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc


class _EntrySummary extends EntrySummary {
  const _EntrySummary({required this.uuid, required this.title, required this.username, required this.url, this.androidPackage, required this.groupUuid, required this.lastModified, required this.iconIndex, this.expiresAt}): super._();
  

@override final  String uuid;
@override final  String title;
@override final  String username;
@override final  String url;
/// Android package of the application the account belongs to, read from a URL
/// `androidapp://...` or from the custom field `AndroidApp` (KeePassDX convention).
@override final  String? androidPackage;
@override final  String groupUuid;
@override final  DateTime lastModified;
/// Index of the standard KeePass icon.
@override final  int iconIndex;
/// When the account stops being valid (KeePass "Expires"), null when it never expires.
@override final  DateTime? expiresAt;

/// Create a copy of EntrySummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EntrySummaryCopyWith<_EntrySummary> get copyWith => __$EntrySummaryCopyWithImpl<_EntrySummary>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EntrySummary&&(identical(other.uuid, uuid) || other.uuid == uuid)&&(identical(other.title, title) || other.title == title)&&(identical(other.username, username) || other.username == username)&&(identical(other.url, url) || other.url == url)&&(identical(other.androidPackage, androidPackage) || other.androidPackage == androidPackage)&&(identical(other.groupUuid, groupUuid) || other.groupUuid == groupUuid)&&(identical(other.lastModified, lastModified) || other.lastModified == lastModified)&&(identical(other.iconIndex, iconIndex) || other.iconIndex == iconIndex)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}


@override
int get hashCode => Object.hash(runtimeType,uuid,title,username,url,androidPackage,groupUuid,lastModified,iconIndex,expiresAt);

@override
String toString() {
  return 'EntrySummary(uuid: $uuid, title: $title, username: $username, url: $url, androidPackage: $androidPackage, groupUuid: $groupUuid, lastModified: $lastModified, iconIndex: $iconIndex, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$EntrySummaryCopyWith<$Res> implements $EntrySummaryCopyWith<$Res> {
  factory _$EntrySummaryCopyWith(_EntrySummary value, $Res Function(_EntrySummary) _then) = __$EntrySummaryCopyWithImpl;
@override @useResult
$Res call({
 String uuid, String title, String username, String url, String? androidPackage, String groupUuid, DateTime lastModified, int iconIndex, DateTime? expiresAt
});




}
/// @nodoc
class __$EntrySummaryCopyWithImpl<$Res>
    implements _$EntrySummaryCopyWith<$Res> {
  __$EntrySummaryCopyWithImpl(this._self, this._then);

  final _EntrySummary _self;
  final $Res Function(_EntrySummary) _then;

/// Create a copy of EntrySummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? uuid = null,Object? title = null,Object? username = null,Object? url = null,Object? androidPackage = freezed,Object? groupUuid = null,Object? lastModified = null,Object? iconIndex = null,Object? expiresAt = freezed,}) {
  return _then(_EntrySummary(
uuid: null == uuid ? _self.uuid : uuid // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,androidPackage: freezed == androidPackage ? _self.androidPackage : androidPackage // ignore: cast_nullable_to_non_nullable
as String?,groupUuid: null == groupUuid ? _self.groupUuid : groupUuid // ignore: cast_nullable_to_non_nullable
as String,lastModified: null == lastModified ? _self.lastModified : lastModified // ignore: cast_nullable_to_non_nullable
as DateTime,iconIndex: null == iconIndex ? _self.iconIndex : iconIndex // ignore: cast_nullable_to_non_nullable
as int,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
