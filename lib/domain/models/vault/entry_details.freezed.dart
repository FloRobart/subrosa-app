// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'entry_details.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EntryDetails {

 String get uuid; String get title; String get username; String get password; String get url; String get notes; List<EntryField> get customFields; String get groupUuid; String get groupName; DateTime get createdAt; DateTime get lastModified; int get iconIndex;/// When the account stops being valid (KeePass "Expires"), null when it never expires.
 DateTime? get expiresAt;
/// Create a copy of EntryDetails
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EntryDetailsCopyWith<EntryDetails> get copyWith => _$EntryDetailsCopyWithImpl<EntryDetails>(this as EntryDetails, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EntryDetails&&(identical(other.uuid, uuid) || other.uuid == uuid)&&(identical(other.title, title) || other.title == title)&&(identical(other.username, username) || other.username == username)&&(identical(other.password, password) || other.password == password)&&(identical(other.url, url) || other.url == url)&&(identical(other.notes, notes) || other.notes == notes)&&const DeepCollectionEquality().equals(other.customFields, customFields)&&(identical(other.groupUuid, groupUuid) || other.groupUuid == groupUuid)&&(identical(other.groupName, groupName) || other.groupName == groupName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.lastModified, lastModified) || other.lastModified == lastModified)&&(identical(other.iconIndex, iconIndex) || other.iconIndex == iconIndex)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}


@override
int get hashCode => Object.hash(runtimeType,uuid,title,username,password,url,notes,const DeepCollectionEquality().hash(customFields),groupUuid,groupName,createdAt,lastModified,iconIndex,expiresAt);

@override
String toString() {
  return 'EntryDetails(uuid: $uuid, title: $title, username: $username, password: $password, url: $url, notes: $notes, customFields: $customFields, groupUuid: $groupUuid, groupName: $groupName, createdAt: $createdAt, lastModified: $lastModified, iconIndex: $iconIndex, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class $EntryDetailsCopyWith<$Res>  {
  factory $EntryDetailsCopyWith(EntryDetails value, $Res Function(EntryDetails) _then) = _$EntryDetailsCopyWithImpl;
@useResult
$Res call({
 String uuid, String title, String username, String password, String url, String notes, List<EntryField> customFields, String groupUuid, String groupName, DateTime createdAt, DateTime lastModified, int iconIndex, DateTime? expiresAt
});




}
/// @nodoc
class _$EntryDetailsCopyWithImpl<$Res>
    implements $EntryDetailsCopyWith<$Res> {
  _$EntryDetailsCopyWithImpl(this._self, this._then);

  final EntryDetails _self;
  final $Res Function(EntryDetails) _then;

/// Create a copy of EntryDetails
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? uuid = null,Object? title = null,Object? username = null,Object? password = null,Object? url = null,Object? notes = null,Object? customFields = null,Object? groupUuid = null,Object? groupName = null,Object? createdAt = null,Object? lastModified = null,Object? iconIndex = null,Object? expiresAt = freezed,}) {
  return _then(_self.copyWith(
uuid: null == uuid ? _self.uuid : uuid // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String,customFields: null == customFields ? _self.customFields : customFields // ignore: cast_nullable_to_non_nullable
as List<EntryField>,groupUuid: null == groupUuid ? _self.groupUuid : groupUuid // ignore: cast_nullable_to_non_nullable
as String,groupName: null == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastModified: null == lastModified ? _self.lastModified : lastModified // ignore: cast_nullable_to_non_nullable
as DateTime,iconIndex: null == iconIndex ? _self.iconIndex : iconIndex // ignore: cast_nullable_to_non_nullable
as int,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [EntryDetails].
extension EntryDetailsPatterns on EntryDetails {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EntryDetails value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EntryDetails() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EntryDetails value)  $default,){
final _that = this;
switch (_that) {
case _EntryDetails():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EntryDetails value)?  $default,){
final _that = this;
switch (_that) {
case _EntryDetails() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String uuid,  String title,  String username,  String password,  String url,  String notes,  List<EntryField> customFields,  String groupUuid,  String groupName,  DateTime createdAt,  DateTime lastModified,  int iconIndex,  DateTime? expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EntryDetails() when $default != null:
return $default(_that.uuid,_that.title,_that.username,_that.password,_that.url,_that.notes,_that.customFields,_that.groupUuid,_that.groupName,_that.createdAt,_that.lastModified,_that.iconIndex,_that.expiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String uuid,  String title,  String username,  String password,  String url,  String notes,  List<EntryField> customFields,  String groupUuid,  String groupName,  DateTime createdAt,  DateTime lastModified,  int iconIndex,  DateTime? expiresAt)  $default,) {final _that = this;
switch (_that) {
case _EntryDetails():
return $default(_that.uuid,_that.title,_that.username,_that.password,_that.url,_that.notes,_that.customFields,_that.groupUuid,_that.groupName,_that.createdAt,_that.lastModified,_that.iconIndex,_that.expiresAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String uuid,  String title,  String username,  String password,  String url,  String notes,  List<EntryField> customFields,  String groupUuid,  String groupName,  DateTime createdAt,  DateTime lastModified,  int iconIndex,  DateTime? expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _EntryDetails() when $default != null:
return $default(_that.uuid,_that.title,_that.username,_that.password,_that.url,_that.notes,_that.customFields,_that.groupUuid,_that.groupName,_that.createdAt,_that.lastModified,_that.iconIndex,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc


class _EntryDetails extends EntryDetails {
  const _EntryDetails({required this.uuid, required this.title, required this.username, required this.password, required this.url, required this.notes, required final  List<EntryField> customFields, required this.groupUuid, required this.groupName, required this.createdAt, required this.lastModified, required this.iconIndex, this.expiresAt}): _customFields = customFields,super._();
  

@override final  String uuid;
@override final  String title;
@override final  String username;
@override final  String password;
@override final  String url;
@override final  String notes;
 final  List<EntryField> _customFields;
@override List<EntryField> get customFields {
  if (_customFields is EqualUnmodifiableListView) return _customFields;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_customFields);
}

@override final  String groupUuid;
@override final  String groupName;
@override final  DateTime createdAt;
@override final  DateTime lastModified;
@override final  int iconIndex;
/// When the account stops being valid (KeePass "Expires"), null when it never expires.
@override final  DateTime? expiresAt;

/// Create a copy of EntryDetails
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EntryDetailsCopyWith<_EntryDetails> get copyWith => __$EntryDetailsCopyWithImpl<_EntryDetails>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EntryDetails&&(identical(other.uuid, uuid) || other.uuid == uuid)&&(identical(other.title, title) || other.title == title)&&(identical(other.username, username) || other.username == username)&&(identical(other.password, password) || other.password == password)&&(identical(other.url, url) || other.url == url)&&(identical(other.notes, notes) || other.notes == notes)&&const DeepCollectionEquality().equals(other._customFields, _customFields)&&(identical(other.groupUuid, groupUuid) || other.groupUuid == groupUuid)&&(identical(other.groupName, groupName) || other.groupName == groupName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.lastModified, lastModified) || other.lastModified == lastModified)&&(identical(other.iconIndex, iconIndex) || other.iconIndex == iconIndex)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}


@override
int get hashCode => Object.hash(runtimeType,uuid,title,username,password,url,notes,const DeepCollectionEquality().hash(_customFields),groupUuid,groupName,createdAt,lastModified,iconIndex,expiresAt);

@override
String toString() {
  return 'EntryDetails(uuid: $uuid, title: $title, username: $username, password: $password, url: $url, notes: $notes, customFields: $customFields, groupUuid: $groupUuid, groupName: $groupName, createdAt: $createdAt, lastModified: $lastModified, iconIndex: $iconIndex, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$EntryDetailsCopyWith<$Res> implements $EntryDetailsCopyWith<$Res> {
  factory _$EntryDetailsCopyWith(_EntryDetails value, $Res Function(_EntryDetails) _then) = __$EntryDetailsCopyWithImpl;
@override @useResult
$Res call({
 String uuid, String title, String username, String password, String url, String notes, List<EntryField> customFields, String groupUuid, String groupName, DateTime createdAt, DateTime lastModified, int iconIndex, DateTime? expiresAt
});




}
/// @nodoc
class __$EntryDetailsCopyWithImpl<$Res>
    implements _$EntryDetailsCopyWith<$Res> {
  __$EntryDetailsCopyWithImpl(this._self, this._then);

  final _EntryDetails _self;
  final $Res Function(_EntryDetails) _then;

/// Create a copy of EntryDetails
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? uuid = null,Object? title = null,Object? username = null,Object? password = null,Object? url = null,Object? notes = null,Object? customFields = null,Object? groupUuid = null,Object? groupName = null,Object? createdAt = null,Object? lastModified = null,Object? iconIndex = null,Object? expiresAt = freezed,}) {
  return _then(_EntryDetails(
uuid: null == uuid ? _self.uuid : uuid // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String,customFields: null == customFields ? _self._customFields : customFields // ignore: cast_nullable_to_non_nullable
as List<EntryField>,groupUuid: null == groupUuid ? _self.groupUuid : groupUuid // ignore: cast_nullable_to_non_nullable
as String,groupName: null == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastModified: null == lastModified ? _self.lastModified : lastModified // ignore: cast_nullable_to_non_nullable
as DateTime,iconIndex: null == iconIndex ? _self.iconIndex : iconIndex // ignore: cast_nullable_to_non_nullable
as int,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
