// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'autofill_match.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AutofillMatch {

 EntrySummary get entry;/// True when the domain or the package of the account is the one of the request,
/// false when the account only looks similar.
 bool get isExact;
/// Create a copy of AutofillMatch
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AutofillMatchCopyWith<AutofillMatch> get copyWith => _$AutofillMatchCopyWithImpl<AutofillMatch>(this as AutofillMatch, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AutofillMatch&&(identical(other.entry, entry) || other.entry == entry)&&(identical(other.isExact, isExact) || other.isExact == isExact));
}


@override
int get hashCode => Object.hash(runtimeType,entry,isExact);

@override
String toString() {
  return 'AutofillMatch(entry: $entry, isExact: $isExact)';
}


}

/// @nodoc
abstract mixin class $AutofillMatchCopyWith<$Res>  {
  factory $AutofillMatchCopyWith(AutofillMatch value, $Res Function(AutofillMatch) _then) = _$AutofillMatchCopyWithImpl;
@useResult
$Res call({
 EntrySummary entry, bool isExact
});


$EntrySummaryCopyWith<$Res> get entry;

}
/// @nodoc
class _$AutofillMatchCopyWithImpl<$Res>
    implements $AutofillMatchCopyWith<$Res> {
  _$AutofillMatchCopyWithImpl(this._self, this._then);

  final AutofillMatch _self;
  final $Res Function(AutofillMatch) _then;

/// Create a copy of AutofillMatch
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? entry = null,Object? isExact = null,}) {
  return _then(_self.copyWith(
entry: null == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as EntrySummary,isExact: null == isExact ? _self.isExact : isExact // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of AutofillMatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EntrySummaryCopyWith<$Res> get entry {
  
  return $EntrySummaryCopyWith<$Res>(_self.entry, (value) {
    return _then(_self.copyWith(entry: value));
  });
}
}


/// Adds pattern-matching-related methods to [AutofillMatch].
extension AutofillMatchPatterns on AutofillMatch {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AutofillMatch value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AutofillMatch() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AutofillMatch value)  $default,){
final _that = this;
switch (_that) {
case _AutofillMatch():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AutofillMatch value)?  $default,){
final _that = this;
switch (_that) {
case _AutofillMatch() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( EntrySummary entry,  bool isExact)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AutofillMatch() when $default != null:
return $default(_that.entry,_that.isExact);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( EntrySummary entry,  bool isExact)  $default,) {final _that = this;
switch (_that) {
case _AutofillMatch():
return $default(_that.entry,_that.isExact);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( EntrySummary entry,  bool isExact)?  $default,) {final _that = this;
switch (_that) {
case _AutofillMatch() when $default != null:
return $default(_that.entry,_that.isExact);case _:
  return null;

}
}

}

/// @nodoc


class _AutofillMatch implements AutofillMatch {
  const _AutofillMatch({required this.entry, required this.isExact});
  

@override final  EntrySummary entry;
/// True when the domain or the package of the account is the one of the request,
/// false when the account only looks similar.
@override final  bool isExact;

/// Create a copy of AutofillMatch
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AutofillMatchCopyWith<_AutofillMatch> get copyWith => __$AutofillMatchCopyWithImpl<_AutofillMatch>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AutofillMatch&&(identical(other.entry, entry) || other.entry == entry)&&(identical(other.isExact, isExact) || other.isExact == isExact));
}


@override
int get hashCode => Object.hash(runtimeType,entry,isExact);

@override
String toString() {
  return 'AutofillMatch(entry: $entry, isExact: $isExact)';
}


}

/// @nodoc
abstract mixin class _$AutofillMatchCopyWith<$Res> implements $AutofillMatchCopyWith<$Res> {
  factory _$AutofillMatchCopyWith(_AutofillMatch value, $Res Function(_AutofillMatch) _then) = __$AutofillMatchCopyWithImpl;
@override @useResult
$Res call({
 EntrySummary entry, bool isExact
});


@override $EntrySummaryCopyWith<$Res> get entry;

}
/// @nodoc
class __$AutofillMatchCopyWithImpl<$Res>
    implements _$AutofillMatchCopyWith<$Res> {
  __$AutofillMatchCopyWithImpl(this._self, this._then);

  final _AutofillMatch _self;
  final $Res Function(_AutofillMatch) _then;

/// Create a copy of AutofillMatch
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? entry = null,Object? isExact = null,}) {
  return _then(_AutofillMatch(
entry: null == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as EntrySummary,isExact: null == isExact ? _self.isExact : isExact // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of AutofillMatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EntrySummaryCopyWith<$Res> get entry {
  
  return $EntrySummaryCopyWith<$Res>(_self.entry, (value) {
    return _then(_self.copyWith(entry: value));
  });
}
}

// dart format on
