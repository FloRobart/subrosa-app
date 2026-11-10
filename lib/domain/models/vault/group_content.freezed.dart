// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'group_content.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GroupContent {

 GroupSummary get group;/// From the root folder to the current one, included.
 List<GroupSummary> get breadcrumbs; List<GroupSummary> get groups; List<EntrySummary> get entries;
/// Create a copy of GroupContent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupContentCopyWith<GroupContent> get copyWith => _$GroupContentCopyWithImpl<GroupContent>(this as GroupContent, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupContent&&(identical(other.group, group) || other.group == group)&&const DeepCollectionEquality().equals(other.breadcrumbs, breadcrumbs)&&const DeepCollectionEquality().equals(other.groups, groups)&&const DeepCollectionEquality().equals(other.entries, entries));
}


@override
int get hashCode => Object.hash(runtimeType,group,const DeepCollectionEquality().hash(breadcrumbs),const DeepCollectionEquality().hash(groups),const DeepCollectionEquality().hash(entries));

@override
String toString() {
  return 'GroupContent(group: $group, breadcrumbs: $breadcrumbs, groups: $groups, entries: $entries)';
}


}

/// @nodoc
abstract mixin class $GroupContentCopyWith<$Res>  {
  factory $GroupContentCopyWith(GroupContent value, $Res Function(GroupContent) _then) = _$GroupContentCopyWithImpl;
@useResult
$Res call({
 GroupSummary group, List<GroupSummary> breadcrumbs, List<GroupSummary> groups, List<EntrySummary> entries
});


$GroupSummaryCopyWith<$Res> get group;

}
/// @nodoc
class _$GroupContentCopyWithImpl<$Res>
    implements $GroupContentCopyWith<$Res> {
  _$GroupContentCopyWithImpl(this._self, this._then);

  final GroupContent _self;
  final $Res Function(GroupContent) _then;

/// Create a copy of GroupContent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? group = null,Object? breadcrumbs = null,Object? groups = null,Object? entries = null,}) {
  return _then(_self.copyWith(
group: null == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as GroupSummary,breadcrumbs: null == breadcrumbs ? _self.breadcrumbs : breadcrumbs // ignore: cast_nullable_to_non_nullable
as List<GroupSummary>,groups: null == groups ? _self.groups : groups // ignore: cast_nullable_to_non_nullable
as List<GroupSummary>,entries: null == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as List<EntrySummary>,
  ));
}
/// Create a copy of GroupContent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GroupSummaryCopyWith<$Res> get group {
  
  return $GroupSummaryCopyWith<$Res>(_self.group, (value) {
    return _then(_self.copyWith(group: value));
  });
}
}


/// Adds pattern-matching-related methods to [GroupContent].
extension GroupContentPatterns on GroupContent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupContent value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupContent() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupContent value)  $default,){
final _that = this;
switch (_that) {
case _GroupContent():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupContent value)?  $default,){
final _that = this;
switch (_that) {
case _GroupContent() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( GroupSummary group,  List<GroupSummary> breadcrumbs,  List<GroupSummary> groups,  List<EntrySummary> entries)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupContent() when $default != null:
return $default(_that.group,_that.breadcrumbs,_that.groups,_that.entries);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( GroupSummary group,  List<GroupSummary> breadcrumbs,  List<GroupSummary> groups,  List<EntrySummary> entries)  $default,) {final _that = this;
switch (_that) {
case _GroupContent():
return $default(_that.group,_that.breadcrumbs,_that.groups,_that.entries);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( GroupSummary group,  List<GroupSummary> breadcrumbs,  List<GroupSummary> groups,  List<EntrySummary> entries)?  $default,) {final _that = this;
switch (_that) {
case _GroupContent() when $default != null:
return $default(_that.group,_that.breadcrumbs,_that.groups,_that.entries);case _:
  return null;

}
}

}

/// @nodoc


class _GroupContent implements GroupContent {
  const _GroupContent({required this.group, required final  List<GroupSummary> breadcrumbs, required final  List<GroupSummary> groups, required final  List<EntrySummary> entries}): _breadcrumbs = breadcrumbs,_groups = groups,_entries = entries;
  

@override final  GroupSummary group;
/// From the root folder to the current one, included.
 final  List<GroupSummary> _breadcrumbs;
/// From the root folder to the current one, included.
@override List<GroupSummary> get breadcrumbs {
  if (_breadcrumbs is EqualUnmodifiableListView) return _breadcrumbs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_breadcrumbs);
}

 final  List<GroupSummary> _groups;
@override List<GroupSummary> get groups {
  if (_groups is EqualUnmodifiableListView) return _groups;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_groups);
}

 final  List<EntrySummary> _entries;
@override List<EntrySummary> get entries {
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entries);
}


/// Create a copy of GroupContent
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupContentCopyWith<_GroupContent> get copyWith => __$GroupContentCopyWithImpl<_GroupContent>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupContent&&(identical(other.group, group) || other.group == group)&&const DeepCollectionEquality().equals(other._breadcrumbs, _breadcrumbs)&&const DeepCollectionEquality().equals(other._groups, _groups)&&const DeepCollectionEquality().equals(other._entries, _entries));
}


@override
int get hashCode => Object.hash(runtimeType,group,const DeepCollectionEquality().hash(_breadcrumbs),const DeepCollectionEquality().hash(_groups),const DeepCollectionEquality().hash(_entries));

@override
String toString() {
  return 'GroupContent(group: $group, breadcrumbs: $breadcrumbs, groups: $groups, entries: $entries)';
}


}

/// @nodoc
abstract mixin class _$GroupContentCopyWith<$Res> implements $GroupContentCopyWith<$Res> {
  factory _$GroupContentCopyWith(_GroupContent value, $Res Function(_GroupContent) _then) = __$GroupContentCopyWithImpl;
@override @useResult
$Res call({
 GroupSummary group, List<GroupSummary> breadcrumbs, List<GroupSummary> groups, List<EntrySummary> entries
});


@override $GroupSummaryCopyWith<$Res> get group;

}
/// @nodoc
class __$GroupContentCopyWithImpl<$Res>
    implements _$GroupContentCopyWith<$Res> {
  __$GroupContentCopyWithImpl(this._self, this._then);

  final _GroupContent _self;
  final $Res Function(_GroupContent) _then;

/// Create a copy of GroupContent
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? group = null,Object? breadcrumbs = null,Object? groups = null,Object? entries = null,}) {
  return _then(_GroupContent(
group: null == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as GroupSummary,breadcrumbs: null == breadcrumbs ? _self._breadcrumbs : breadcrumbs // ignore: cast_nullable_to_non_nullable
as List<GroupSummary>,groups: null == groups ? _self._groups : groups // ignore: cast_nullable_to_non_nullable
as List<GroupSummary>,entries: null == entries ? _self._entries : entries // ignore: cast_nullable_to_non_nullable
as List<EntrySummary>,
  ));
}

/// Create a copy of GroupContent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GroupSummaryCopyWith<$Res> get group {
  
  return $GroupSummaryCopyWith<$Res>(_self.group, (value) {
    return _then(_self.copyWith(group: value));
  });
}
}

// dart format on
