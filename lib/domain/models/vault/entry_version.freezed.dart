// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'entry_version.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EntryVersion {

/// The account as it was. Its modification date is the one of this version.
 EntryDetails get details;/// When the next version replaced this one.
 DateTime get replacedAt;/// The fields that the next version changed or removed, with their old value.
 List<EntryField> get replacedFields;/// The names of the fields that the next version added.
 List<String> get addedFieldNames;
/// Create a copy of EntryVersion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EntryVersionCopyWith<EntryVersion> get copyWith => _$EntryVersionCopyWithImpl<EntryVersion>(this as EntryVersion, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EntryVersion&&(identical(other.details, details) || other.details == details)&&(identical(other.replacedAt, replacedAt) || other.replacedAt == replacedAt)&&const DeepCollectionEquality().equals(other.replacedFields, replacedFields)&&const DeepCollectionEquality().equals(other.addedFieldNames, addedFieldNames));
}


@override
int get hashCode => Object.hash(runtimeType,details,replacedAt,const DeepCollectionEquality().hash(replacedFields),const DeepCollectionEquality().hash(addedFieldNames));

@override
String toString() {
  return 'EntryVersion(details: $details, replacedAt: $replacedAt, replacedFields: $replacedFields, addedFieldNames: $addedFieldNames)';
}


}

/// @nodoc
abstract mixin class $EntryVersionCopyWith<$Res>  {
  factory $EntryVersionCopyWith(EntryVersion value, $Res Function(EntryVersion) _then) = _$EntryVersionCopyWithImpl;
@useResult
$Res call({
 EntryDetails details, DateTime replacedAt, List<EntryField> replacedFields, List<String> addedFieldNames
});


$EntryDetailsCopyWith<$Res> get details;

}
/// @nodoc
class _$EntryVersionCopyWithImpl<$Res>
    implements $EntryVersionCopyWith<$Res> {
  _$EntryVersionCopyWithImpl(this._self, this._then);

  final EntryVersion _self;
  final $Res Function(EntryVersion) _then;

/// Create a copy of EntryVersion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? details = null,Object? replacedAt = null,Object? replacedFields = null,Object? addedFieldNames = null,}) {
  return _then(_self.copyWith(
details: null == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as EntryDetails,replacedAt: null == replacedAt ? _self.replacedAt : replacedAt // ignore: cast_nullable_to_non_nullable
as DateTime,replacedFields: null == replacedFields ? _self.replacedFields : replacedFields // ignore: cast_nullable_to_non_nullable
as List<EntryField>,addedFieldNames: null == addedFieldNames ? _self.addedFieldNames : addedFieldNames // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}
/// Create a copy of EntryVersion
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EntryDetailsCopyWith<$Res> get details {
  
  return $EntryDetailsCopyWith<$Res>(_self.details, (value) {
    return _then(_self.copyWith(details: value));
  });
}
}


/// Adds pattern-matching-related methods to [EntryVersion].
extension EntryVersionPatterns on EntryVersion {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EntryVersion value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EntryVersion() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EntryVersion value)  $default,){
final _that = this;
switch (_that) {
case _EntryVersion():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EntryVersion value)?  $default,){
final _that = this;
switch (_that) {
case _EntryVersion() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( EntryDetails details,  DateTime replacedAt,  List<EntryField> replacedFields,  List<String> addedFieldNames)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EntryVersion() when $default != null:
return $default(_that.details,_that.replacedAt,_that.replacedFields,_that.addedFieldNames);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( EntryDetails details,  DateTime replacedAt,  List<EntryField> replacedFields,  List<String> addedFieldNames)  $default,) {final _that = this;
switch (_that) {
case _EntryVersion():
return $default(_that.details,_that.replacedAt,_that.replacedFields,_that.addedFieldNames);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( EntryDetails details,  DateTime replacedAt,  List<EntryField> replacedFields,  List<String> addedFieldNames)?  $default,) {final _that = this;
switch (_that) {
case _EntryVersion() when $default != null:
return $default(_that.details,_that.replacedAt,_that.replacedFields,_that.addedFieldNames);case _:
  return null;

}
}

}

/// @nodoc


class _EntryVersion implements EntryVersion {
  const _EntryVersion({required this.details, required this.replacedAt, required final  List<EntryField> replacedFields, required final  List<String> addedFieldNames}): _replacedFields = replacedFields,_addedFieldNames = addedFieldNames;
  

/// The account as it was. Its modification date is the one of this version.
@override final  EntryDetails details;
/// When the next version replaced this one.
@override final  DateTime replacedAt;
/// The fields that the next version changed or removed, with their old value.
 final  List<EntryField> _replacedFields;
/// The fields that the next version changed or removed, with their old value.
@override List<EntryField> get replacedFields {
  if (_replacedFields is EqualUnmodifiableListView) return _replacedFields;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_replacedFields);
}

/// The names of the fields that the next version added.
 final  List<String> _addedFieldNames;
/// The names of the fields that the next version added.
@override List<String> get addedFieldNames {
  if (_addedFieldNames is EqualUnmodifiableListView) return _addedFieldNames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_addedFieldNames);
}


/// Create a copy of EntryVersion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EntryVersionCopyWith<_EntryVersion> get copyWith => __$EntryVersionCopyWithImpl<_EntryVersion>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EntryVersion&&(identical(other.details, details) || other.details == details)&&(identical(other.replacedAt, replacedAt) || other.replacedAt == replacedAt)&&const DeepCollectionEquality().equals(other._replacedFields, _replacedFields)&&const DeepCollectionEquality().equals(other._addedFieldNames, _addedFieldNames));
}


@override
int get hashCode => Object.hash(runtimeType,details,replacedAt,const DeepCollectionEquality().hash(_replacedFields),const DeepCollectionEquality().hash(_addedFieldNames));

@override
String toString() {
  return 'EntryVersion(details: $details, replacedAt: $replacedAt, replacedFields: $replacedFields, addedFieldNames: $addedFieldNames)';
}


}

/// @nodoc
abstract mixin class _$EntryVersionCopyWith<$Res> implements $EntryVersionCopyWith<$Res> {
  factory _$EntryVersionCopyWith(_EntryVersion value, $Res Function(_EntryVersion) _then) = __$EntryVersionCopyWithImpl;
@override @useResult
$Res call({
 EntryDetails details, DateTime replacedAt, List<EntryField> replacedFields, List<String> addedFieldNames
});


@override $EntryDetailsCopyWith<$Res> get details;

}
/// @nodoc
class __$EntryVersionCopyWithImpl<$Res>
    implements _$EntryVersionCopyWith<$Res> {
  __$EntryVersionCopyWithImpl(this._self, this._then);

  final _EntryVersion _self;
  final $Res Function(_EntryVersion) _then;

/// Create a copy of EntryVersion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? details = null,Object? replacedAt = null,Object? replacedFields = null,Object? addedFieldNames = null,}) {
  return _then(_EntryVersion(
details: null == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as EntryDetails,replacedAt: null == replacedAt ? _self.replacedAt : replacedAt // ignore: cast_nullable_to_non_nullable
as DateTime,replacedFields: null == replacedFields ? _self._replacedFields : replacedFields // ignore: cast_nullable_to_non_nullable
as List<EntryField>,addedFieldNames: null == addedFieldNames ? _self._addedFieldNames : addedFieldNames // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

/// Create a copy of EntryVersion
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EntryDetailsCopyWith<$Res> get details {
  
  return $EntryDetailsCopyWith<$Res>(_self.details, (value) {
    return _then(_self.copyWith(details: value));
  });
}
}

// dart format on
