// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dashboard_layout.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DashboardWidgetPlacement {

/// `null` when the stored kind is unknown to this app version (written
/// by a newer version); such entries are dropped when the layout loads.
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) DashboardWidgetKind? get kind;@JsonKey(unknownEnumValue: DashboardWidgetSize.small) DashboardWidgetSize get size;
/// Create a copy of DashboardWidgetPlacement
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DashboardWidgetPlacementCopyWith<DashboardWidgetPlacement> get copyWith => _$DashboardWidgetPlacementCopyWithImpl<DashboardWidgetPlacement>(this as DashboardWidgetPlacement, _$identity);

  /// Serializes this DashboardWidgetPlacement to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DashboardWidgetPlacement&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.size, size) || other.size == size));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,kind,size);

@override
String toString() {
  return 'DashboardWidgetPlacement(kind: $kind, size: $size)';
}


}

/// @nodoc
abstract mixin class $DashboardWidgetPlacementCopyWith<$Res>  {
  factory $DashboardWidgetPlacementCopyWith(DashboardWidgetPlacement value, $Res Function(DashboardWidgetPlacement) _then) = _$DashboardWidgetPlacementCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) DashboardWidgetKind? kind,@JsonKey(unknownEnumValue: DashboardWidgetSize.small) DashboardWidgetSize size
});




}
/// @nodoc
class _$DashboardWidgetPlacementCopyWithImpl<$Res>
    implements $DashboardWidgetPlacementCopyWith<$Res> {
  _$DashboardWidgetPlacementCopyWithImpl(this._self, this._then);

  final DashboardWidgetPlacement _self;
  final $Res Function(DashboardWidgetPlacement) _then;

/// Create a copy of DashboardWidgetPlacement
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = freezed,Object? size = null,}) {
  return _then(_self.copyWith(
kind: freezed == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as DashboardWidgetKind?,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as DashboardWidgetSize,
  ));
}

}


/// Adds pattern-matching-related methods to [DashboardWidgetPlacement].
extension DashboardWidgetPlacementPatterns on DashboardWidgetPlacement {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DashboardWidgetPlacement value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DashboardWidgetPlacement() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DashboardWidgetPlacement value)  $default,){
final _that = this;
switch (_that) {
case _DashboardWidgetPlacement():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DashboardWidgetPlacement value)?  $default,){
final _that = this;
switch (_that) {
case _DashboardWidgetPlacement() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  DashboardWidgetKind? kind, @JsonKey(unknownEnumValue: DashboardWidgetSize.small)  DashboardWidgetSize size)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DashboardWidgetPlacement() when $default != null:
return $default(_that.kind,_that.size);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  DashboardWidgetKind? kind, @JsonKey(unknownEnumValue: DashboardWidgetSize.small)  DashboardWidgetSize size)  $default,) {final _that = this;
switch (_that) {
case _DashboardWidgetPlacement():
return $default(_that.kind,_that.size);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  DashboardWidgetKind? kind, @JsonKey(unknownEnumValue: DashboardWidgetSize.small)  DashboardWidgetSize size)?  $default,) {final _that = this;
switch (_that) {
case _DashboardWidgetPlacement() when $default != null:
return $default(_that.kind,_that.size);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DashboardWidgetPlacement implements DashboardWidgetPlacement {
  const _DashboardWidgetPlacement({@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) required this.kind, @JsonKey(unknownEnumValue: DashboardWidgetSize.small) this.size = DashboardWidgetSize.small});
  factory _DashboardWidgetPlacement.fromJson(Map<String, dynamic> json) => _$DashboardWidgetPlacementFromJson(json);

/// `null` when the stored kind is unknown to this app version (written
/// by a newer version); such entries are dropped when the layout loads.
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  DashboardWidgetKind? kind;
@override@JsonKey(unknownEnumValue: DashboardWidgetSize.small) final  DashboardWidgetSize size;

/// Create a copy of DashboardWidgetPlacement
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DashboardWidgetPlacementCopyWith<_DashboardWidgetPlacement> get copyWith => __$DashboardWidgetPlacementCopyWithImpl<_DashboardWidgetPlacement>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DashboardWidgetPlacementToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DashboardWidgetPlacement&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.size, size) || other.size == size));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,kind,size);

@override
String toString() {
  return 'DashboardWidgetPlacement(kind: $kind, size: $size)';
}


}

/// @nodoc
abstract mixin class _$DashboardWidgetPlacementCopyWith<$Res> implements $DashboardWidgetPlacementCopyWith<$Res> {
  factory _$DashboardWidgetPlacementCopyWith(_DashboardWidgetPlacement value, $Res Function(_DashboardWidgetPlacement) _then) = __$DashboardWidgetPlacementCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) DashboardWidgetKind? kind,@JsonKey(unknownEnumValue: DashboardWidgetSize.small) DashboardWidgetSize size
});




}
/// @nodoc
class __$DashboardWidgetPlacementCopyWithImpl<$Res>
    implements _$DashboardWidgetPlacementCopyWith<$Res> {
  __$DashboardWidgetPlacementCopyWithImpl(this._self, this._then);

  final _DashboardWidgetPlacement _self;
  final $Res Function(_DashboardWidgetPlacement) _then;

/// Create a copy of DashboardWidgetPlacement
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = freezed,Object? size = null,}) {
  return _then(_DashboardWidgetPlacement(
kind: freezed == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as DashboardWidgetKind?,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as DashboardWidgetSize,
  ));
}


}

// dart format on
