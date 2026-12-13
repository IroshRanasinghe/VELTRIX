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
mixin _$ThemePreferences {

/// The night style: [AppThemeMode.automotive] or [AppThemeMode.dark].
@JsonKey(unknownEnumValue: AppThemeMode.automotive, readValue: _readNightStyle) AppThemeMode get mode;@JsonKey(unknownEnumValue: DayNightMode.auto, readValue: _readDayNight) DayNightMode get dayNight; bool get matchVehicle;@JsonKey(unknownEnumValue: AccentColorOption.cyan, readValue: _readAccent) AccentColorOption get accent;
/// Create a copy of ThemePreferences
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ThemePreferencesCopyWith<ThemePreferences> get copyWith => _$ThemePreferencesCopyWithImpl<ThemePreferences>(this as ThemePreferences, _$identity);

  /// Serializes this ThemePreferences to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ThemePreferences&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.dayNight, dayNight) || other.dayNight == dayNight)&&(identical(other.matchVehicle, matchVehicle) || other.matchVehicle == matchVehicle)&&(identical(other.accent, accent) || other.accent == accent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,mode,dayNight,matchVehicle,accent);

@override
String toString() {
  return 'ThemePreferences(mode: $mode, dayNight: $dayNight, matchVehicle: $matchVehicle, accent: $accent)';
}


}

/// @nodoc
abstract mixin class $ThemePreferencesCopyWith<$Res>  {
  factory $ThemePreferencesCopyWith(ThemePreferences value, $Res Function(ThemePreferences) _then) = _$ThemePreferencesCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: AppThemeMode.automotive, readValue: _readNightStyle) AppThemeMode mode,@JsonKey(unknownEnumValue: DayNightMode.auto, readValue: _readDayNight) DayNightMode dayNight, bool matchVehicle,@JsonKey(unknownEnumValue: AccentColorOption.cyan, readValue: _readAccent) AccentColorOption accent
});




}
/// @nodoc
class _$ThemePreferencesCopyWithImpl<$Res>
    implements $ThemePreferencesCopyWith<$Res> {
  _$ThemePreferencesCopyWithImpl(this._self, this._then);

  final ThemePreferences _self;
  final $Res Function(ThemePreferences) _then;

/// Create a copy of ThemePreferences
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? dayNight = null,Object? matchVehicle = null,Object? accent = null,}) {
  return _then(_self.copyWith(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as AppThemeMode,dayNight: null == dayNight ? _self.dayNight : dayNight // ignore: cast_nullable_to_non_nullable
as DayNightMode,matchVehicle: null == matchVehicle ? _self.matchVehicle : matchVehicle // ignore: cast_nullable_to_non_nullable
as bool,accent: null == accent ? _self.accent : accent // ignore: cast_nullable_to_non_nullable
as AccentColorOption,
  ));
}

}


/// Adds pattern-matching-related methods to [ThemePreferences].
extension ThemePreferencesPatterns on ThemePreferences {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ThemePreferences value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ThemePreferences() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ThemePreferences value)  $default,){
final _that = this;
switch (_that) {
case _ThemePreferences():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ThemePreferences value)?  $default,){
final _that = this;
switch (_that) {
case _ThemePreferences() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: AppThemeMode.automotive, readValue: _readNightStyle)  AppThemeMode mode, @JsonKey(unknownEnumValue: DayNightMode.auto, readValue: _readDayNight)  DayNightMode dayNight,  bool matchVehicle, @JsonKey(unknownEnumValue: AccentColorOption.cyan, readValue: _readAccent)  AccentColorOption accent)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ThemePreferences() when $default != null:
return $default(_that.mode,_that.dayNight,_that.matchVehicle,_that.accent);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: AppThemeMode.automotive, readValue: _readNightStyle)  AppThemeMode mode, @JsonKey(unknownEnumValue: DayNightMode.auto, readValue: _readDayNight)  DayNightMode dayNight,  bool matchVehicle, @JsonKey(unknownEnumValue: AccentColorOption.cyan, readValue: _readAccent)  AccentColorOption accent)  $default,) {final _that = this;
switch (_that) {
case _ThemePreferences():
return $default(_that.mode,_that.dayNight,_that.matchVehicle,_that.accent);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(unknownEnumValue: AppThemeMode.automotive, readValue: _readNightStyle)  AppThemeMode mode, @JsonKey(unknownEnumValue: DayNightMode.auto, readValue: _readDayNight)  DayNightMode dayNight,  bool matchVehicle, @JsonKey(unknownEnumValue: AccentColorOption.cyan, readValue: _readAccent)  AccentColorOption accent)?  $default,) {final _that = this;
switch (_that) {
case _ThemePreferences() when $default != null:
return $default(_that.mode,_that.dayNight,_that.matchVehicle,_that.accent);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ThemePreferences implements ThemePreferences {
  const _ThemePreferences({@JsonKey(unknownEnumValue: AppThemeMode.automotive, readValue: _readNightStyle) this.mode = AppThemeMode.automotive, @JsonKey(unknownEnumValue: DayNightMode.auto, readValue: _readDayNight) this.dayNight = DayNightMode.auto, this.matchVehicle = false, @JsonKey(unknownEnumValue: AccentColorOption.cyan, readValue: _readAccent) this.accent = AccentColorOption.cyan});
  factory _ThemePreferences.fromJson(Map<String, dynamic> json) => _$ThemePreferencesFromJson(json);

/// The night style: [AppThemeMode.automotive] or [AppThemeMode.dark].
@override@JsonKey(unknownEnumValue: AppThemeMode.automotive, readValue: _readNightStyle) final  AppThemeMode mode;
@override@JsonKey(unknownEnumValue: DayNightMode.auto, readValue: _readDayNight) final  DayNightMode dayNight;
@override@JsonKey() final  bool matchVehicle;
@override@JsonKey(unknownEnumValue: AccentColorOption.cyan, readValue: _readAccent) final  AccentColorOption accent;

/// Create a copy of ThemePreferences
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ThemePreferencesCopyWith<_ThemePreferences> get copyWith => __$ThemePreferencesCopyWithImpl<_ThemePreferences>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ThemePreferencesToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ThemePreferences&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.dayNight, dayNight) || other.dayNight == dayNight)&&(identical(other.matchVehicle, matchVehicle) || other.matchVehicle == matchVehicle)&&(identical(other.accent, accent) || other.accent == accent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,mode,dayNight,matchVehicle,accent);

@override
String toString() {
  return 'ThemePreferences(mode: $mode, dayNight: $dayNight, matchVehicle: $matchVehicle, accent: $accent)';
}


}

/// @nodoc
abstract mixin class _$ThemePreferencesCopyWith<$Res> implements $ThemePreferencesCopyWith<$Res> {
  factory _$ThemePreferencesCopyWith(_ThemePreferences value, $Res Function(_ThemePreferences) _then) = __$ThemePreferencesCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: AppThemeMode.automotive, readValue: _readNightStyle) AppThemeMode mode,@JsonKey(unknownEnumValue: DayNightMode.auto, readValue: _readDayNight) DayNightMode dayNight, bool matchVehicle,@JsonKey(unknownEnumValue: AccentColorOption.cyan, readValue: _readAccent) AccentColorOption accent
});




}
/// @nodoc
class __$ThemePreferencesCopyWithImpl<$Res>
    implements _$ThemePreferencesCopyWith<$Res> {
  __$ThemePreferencesCopyWithImpl(this._self, this._then);

  final _ThemePreferences _self;
  final $Res Function(_ThemePreferences) _then;

/// Create a copy of ThemePreferences
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? dayNight = null,Object? matchVehicle = null,Object? accent = null,}) {
  return _then(_ThemePreferences(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as AppThemeMode,dayNight: null == dayNight ? _self.dayNight : dayNight // ignore: cast_nullable_to_non_nullable
as DayNightMode,matchVehicle: null == matchVehicle ? _self.matchVehicle : matchVehicle // ignore: cast_nullable_to_non_nullable
as bool,accent: null == accent ? _self.accent : accent // ignore: cast_nullable_to_non_nullable
as AccentColorOption,
  ));
}


}


/// @nodoc
mixin _$DashboardPreferences {

 bool get use24HourClock; bool get showSeconds;/// Widgets in placement order. `null` means the default layout; an empty
/// list is a deliberately empty dashboard.
 List<DashboardWidgetPlacement>? get layout;/// Unused: modules the user once pinned to the navigation rail, by
/// `FeatureDestination` name. The rail is fixed since phase 1 (Home,
/// Maps, Music, Phone, Radio, Apps, Settings); the field stays so
/// stored settings keep loading and saving unchanged.
 List<String>? get dock;/// Which Home arrangement wide and short landscape screens show.
@JsonKey(unknownEnumValue: HomeStyle.hero) HomeStyle get homeStyle;
/// Create a copy of DashboardPreferences
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DashboardPreferencesCopyWith<DashboardPreferences> get copyWith => _$DashboardPreferencesCopyWithImpl<DashboardPreferences>(this as DashboardPreferences, _$identity);

  /// Serializes this DashboardPreferences to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DashboardPreferences&&(identical(other.use24HourClock, use24HourClock) || other.use24HourClock == use24HourClock)&&(identical(other.showSeconds, showSeconds) || other.showSeconds == showSeconds)&&const DeepCollectionEquality().equals(other.layout, layout)&&const DeepCollectionEquality().equals(other.dock, dock)&&(identical(other.homeStyle, homeStyle) || other.homeStyle == homeStyle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,use24HourClock,showSeconds,const DeepCollectionEquality().hash(layout),const DeepCollectionEquality().hash(dock),homeStyle);

@override
String toString() {
  return 'DashboardPreferences(use24HourClock: $use24HourClock, showSeconds: $showSeconds, layout: $layout, dock: $dock, homeStyle: $homeStyle)';
}


}

/// @nodoc
abstract mixin class $DashboardPreferencesCopyWith<$Res>  {
  factory $DashboardPreferencesCopyWith(DashboardPreferences value, $Res Function(DashboardPreferences) _then) = _$DashboardPreferencesCopyWithImpl;
@useResult
$Res call({
 bool use24HourClock, bool showSeconds, List<DashboardWidgetPlacement>? layout, List<String>? dock,@JsonKey(unknownEnumValue: HomeStyle.hero) HomeStyle homeStyle
});




}
/// @nodoc
class _$DashboardPreferencesCopyWithImpl<$Res>
    implements $DashboardPreferencesCopyWith<$Res> {
  _$DashboardPreferencesCopyWithImpl(this._self, this._then);

  final DashboardPreferences _self;
  final $Res Function(DashboardPreferences) _then;

/// Create a copy of DashboardPreferences
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? use24HourClock = null,Object? showSeconds = null,Object? layout = freezed,Object? dock = freezed,Object? homeStyle = null,}) {
  return _then(_self.copyWith(
use24HourClock: null == use24HourClock ? _self.use24HourClock : use24HourClock // ignore: cast_nullable_to_non_nullable
as bool,showSeconds: null == showSeconds ? _self.showSeconds : showSeconds // ignore: cast_nullable_to_non_nullable
as bool,layout: freezed == layout ? _self.layout : layout // ignore: cast_nullable_to_non_nullable
as List<DashboardWidgetPlacement>?,dock: freezed == dock ? _self.dock : dock // ignore: cast_nullable_to_non_nullable
as List<String>?,homeStyle: null == homeStyle ? _self.homeStyle : homeStyle // ignore: cast_nullable_to_non_nullable
as HomeStyle,
  ));
}

}


/// Adds pattern-matching-related methods to [DashboardPreferences].
extension DashboardPreferencesPatterns on DashboardPreferences {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DashboardPreferences value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DashboardPreferences() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DashboardPreferences value)  $default,){
final _that = this;
switch (_that) {
case _DashboardPreferences():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DashboardPreferences value)?  $default,){
final _that = this;
switch (_that) {
case _DashboardPreferences() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool use24HourClock,  bool showSeconds,  List<DashboardWidgetPlacement>? layout,  List<String>? dock, @JsonKey(unknownEnumValue: HomeStyle.hero)  HomeStyle homeStyle)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DashboardPreferences() when $default != null:
return $default(_that.use24HourClock,_that.showSeconds,_that.layout,_that.dock,_that.homeStyle);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool use24HourClock,  bool showSeconds,  List<DashboardWidgetPlacement>? layout,  List<String>? dock, @JsonKey(unknownEnumValue: HomeStyle.hero)  HomeStyle homeStyle)  $default,) {final _that = this;
switch (_that) {
case _DashboardPreferences():
return $default(_that.use24HourClock,_that.showSeconds,_that.layout,_that.dock,_that.homeStyle);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool use24HourClock,  bool showSeconds,  List<DashboardWidgetPlacement>? layout,  List<String>? dock, @JsonKey(unknownEnumValue: HomeStyle.hero)  HomeStyle homeStyle)?  $default,) {final _that = this;
switch (_that) {
case _DashboardPreferences() when $default != null:
return $default(_that.use24HourClock,_that.showSeconds,_that.layout,_that.dock,_that.homeStyle);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DashboardPreferences implements DashboardPreferences {
  const _DashboardPreferences({this.use24HourClock = true, this.showSeconds = false, final  List<DashboardWidgetPlacement>? layout, final  List<String>? dock, @JsonKey(unknownEnumValue: HomeStyle.hero) this.homeStyle = HomeStyle.hero}): _layout = layout,_dock = dock;
  factory _DashboardPreferences.fromJson(Map<String, dynamic> json) => _$DashboardPreferencesFromJson(json);

@override@JsonKey() final  bool use24HourClock;
@override@JsonKey() final  bool showSeconds;
/// Widgets in placement order. `null` means the default layout; an empty
/// list is a deliberately empty dashboard.
 final  List<DashboardWidgetPlacement>? _layout;
/// Widgets in placement order. `null` means the default layout; an empty
/// list is a deliberately empty dashboard.
@override List<DashboardWidgetPlacement>? get layout {
  final value = _layout;
  if (value == null) return null;
  if (_layout is EqualUnmodifiableListView) return _layout;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Unused: modules the user once pinned to the navigation rail, by
/// `FeatureDestination` name. The rail is fixed since phase 1 (Home,
/// Maps, Music, Phone, Radio, Apps, Settings); the field stays so
/// stored settings keep loading and saving unchanged.
 final  List<String>? _dock;
/// Unused: modules the user once pinned to the navigation rail, by
/// `FeatureDestination` name. The rail is fixed since phase 1 (Home,
/// Maps, Music, Phone, Radio, Apps, Settings); the field stays so
/// stored settings keep loading and saving unchanged.
@override List<String>? get dock {
  final value = _dock;
  if (value == null) return null;
  if (_dock is EqualUnmodifiableListView) return _dock;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Which Home arrangement wide and short landscape screens show.
@override@JsonKey(unknownEnumValue: HomeStyle.hero) final  HomeStyle homeStyle;

/// Create a copy of DashboardPreferences
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DashboardPreferencesCopyWith<_DashboardPreferences> get copyWith => __$DashboardPreferencesCopyWithImpl<_DashboardPreferences>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DashboardPreferencesToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DashboardPreferences&&(identical(other.use24HourClock, use24HourClock) || other.use24HourClock == use24HourClock)&&(identical(other.showSeconds, showSeconds) || other.showSeconds == showSeconds)&&const DeepCollectionEquality().equals(other._layout, _layout)&&const DeepCollectionEquality().equals(other._dock, _dock)&&(identical(other.homeStyle, homeStyle) || other.homeStyle == homeStyle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,use24HourClock,showSeconds,const DeepCollectionEquality().hash(_layout),const DeepCollectionEquality().hash(_dock),homeStyle);

@override
String toString() {
  return 'DashboardPreferences(use24HourClock: $use24HourClock, showSeconds: $showSeconds, layout: $layout, dock: $dock, homeStyle: $homeStyle)';
}


}

/// @nodoc
abstract mixin class _$DashboardPreferencesCopyWith<$Res> implements $DashboardPreferencesCopyWith<$Res> {
  factory _$DashboardPreferencesCopyWith(_DashboardPreferences value, $Res Function(_DashboardPreferences) _then) = __$DashboardPreferencesCopyWithImpl;
@override @useResult
$Res call({
 bool use24HourClock, bool showSeconds, List<DashboardWidgetPlacement>? layout, List<String>? dock,@JsonKey(unknownEnumValue: HomeStyle.hero) HomeStyle homeStyle
});




}
/// @nodoc
class __$DashboardPreferencesCopyWithImpl<$Res>
    implements _$DashboardPreferencesCopyWith<$Res> {
  __$DashboardPreferencesCopyWithImpl(this._self, this._then);

  final _DashboardPreferences _self;
  final $Res Function(_DashboardPreferences) _then;

/// Create a copy of DashboardPreferences
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? use24HourClock = null,Object? showSeconds = null,Object? layout = freezed,Object? dock = freezed,Object? homeStyle = null,}) {
  return _then(_DashboardPreferences(
use24HourClock: null == use24HourClock ? _self.use24HourClock : use24HourClock // ignore: cast_nullable_to_non_nullable
as bool,showSeconds: null == showSeconds ? _self.showSeconds : showSeconds // ignore: cast_nullable_to_non_nullable
as bool,layout: freezed == layout ? _self._layout : layout // ignore: cast_nullable_to_non_nullable
as List<DashboardWidgetPlacement>?,dock: freezed == dock ? _self._dock : dock // ignore: cast_nullable_to_non_nullable
as List<String>?,homeStyle: null == homeStyle ? _self.homeStyle : homeStyle // ignore: cast_nullable_to_non_nullable
as HomeStyle,
  ));
}


}


/// @nodoc
mixin _$UiPreferences {

/// Extra text scale on top of the OS setting, for distance viewing.
 double get textScale; bool get reduceMotion;@JsonKey(unknownEnumValue: MotionLevel.full, readValue: _readMotion) MotionLevel get motion;@JsonKey(unknownEnumValue: DisplayDensity.comfort) DisplayDensity get density; bool get fullScreen; bool get hapticFeedback;/// Colours the Home gauge by real acceleration (Ion steady, amber speeding up).
 bool get speedColouredGauge;
/// Create a copy of UiPreferences
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UiPreferencesCopyWith<UiPreferences> get copyWith => _$UiPreferencesCopyWithImpl<UiPreferences>(this as UiPreferences, _$identity);

  /// Serializes this UiPreferences to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UiPreferences&&(identical(other.textScale, textScale) || other.textScale == textScale)&&(identical(other.reduceMotion, reduceMotion) || other.reduceMotion == reduceMotion)&&(identical(other.motion, motion) || other.motion == motion)&&(identical(other.density, density) || other.density == density)&&(identical(other.fullScreen, fullScreen) || other.fullScreen == fullScreen)&&(identical(other.hapticFeedback, hapticFeedback) || other.hapticFeedback == hapticFeedback)&&(identical(other.speedColouredGauge, speedColouredGauge) || other.speedColouredGauge == speedColouredGauge));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,textScale,reduceMotion,motion,density,fullScreen,hapticFeedback,speedColouredGauge);

@override
String toString() {
  return 'UiPreferences(textScale: $textScale, reduceMotion: $reduceMotion, motion: $motion, density: $density, fullScreen: $fullScreen, hapticFeedback: $hapticFeedback, speedColouredGauge: $speedColouredGauge)';
}


}

/// @nodoc
abstract mixin class $UiPreferencesCopyWith<$Res>  {
  factory $UiPreferencesCopyWith(UiPreferences value, $Res Function(UiPreferences) _then) = _$UiPreferencesCopyWithImpl;
@useResult
$Res call({
 double textScale, bool reduceMotion,@JsonKey(unknownEnumValue: MotionLevel.full, readValue: _readMotion) MotionLevel motion,@JsonKey(unknownEnumValue: DisplayDensity.comfort) DisplayDensity density, bool fullScreen, bool hapticFeedback, bool speedColouredGauge
});




}
/// @nodoc
class _$UiPreferencesCopyWithImpl<$Res>
    implements $UiPreferencesCopyWith<$Res> {
  _$UiPreferencesCopyWithImpl(this._self, this._then);

  final UiPreferences _self;
  final $Res Function(UiPreferences) _then;

/// Create a copy of UiPreferences
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? textScale = null,Object? reduceMotion = null,Object? motion = null,Object? density = null,Object? fullScreen = null,Object? hapticFeedback = null,Object? speedColouredGauge = null,}) {
  return _then(_self.copyWith(
textScale: null == textScale ? _self.textScale : textScale // ignore: cast_nullable_to_non_nullable
as double,reduceMotion: null == reduceMotion ? _self.reduceMotion : reduceMotion // ignore: cast_nullable_to_non_nullable
as bool,motion: null == motion ? _self.motion : motion // ignore: cast_nullable_to_non_nullable
as MotionLevel,density: null == density ? _self.density : density // ignore: cast_nullable_to_non_nullable
as DisplayDensity,fullScreen: null == fullScreen ? _self.fullScreen : fullScreen // ignore: cast_nullable_to_non_nullable
as bool,hapticFeedback: null == hapticFeedback ? _self.hapticFeedback : hapticFeedback // ignore: cast_nullable_to_non_nullable
as bool,speedColouredGauge: null == speedColouredGauge ? _self.speedColouredGauge : speedColouredGauge // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [UiPreferences].
extension UiPreferencesPatterns on UiPreferences {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UiPreferences value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UiPreferences() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UiPreferences value)  $default,){
final _that = this;
switch (_that) {
case _UiPreferences():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UiPreferences value)?  $default,){
final _that = this;
switch (_that) {
case _UiPreferences() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double textScale,  bool reduceMotion, @JsonKey(unknownEnumValue: MotionLevel.full, readValue: _readMotion)  MotionLevel motion, @JsonKey(unknownEnumValue: DisplayDensity.comfort)  DisplayDensity density,  bool fullScreen,  bool hapticFeedback,  bool speedColouredGauge)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UiPreferences() when $default != null:
return $default(_that.textScale,_that.reduceMotion,_that.motion,_that.density,_that.fullScreen,_that.hapticFeedback,_that.speedColouredGauge);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double textScale,  bool reduceMotion, @JsonKey(unknownEnumValue: MotionLevel.full, readValue: _readMotion)  MotionLevel motion, @JsonKey(unknownEnumValue: DisplayDensity.comfort)  DisplayDensity density,  bool fullScreen,  bool hapticFeedback,  bool speedColouredGauge)  $default,) {final _that = this;
switch (_that) {
case _UiPreferences():
return $default(_that.textScale,_that.reduceMotion,_that.motion,_that.density,_that.fullScreen,_that.hapticFeedback,_that.speedColouredGauge);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double textScale,  bool reduceMotion, @JsonKey(unknownEnumValue: MotionLevel.full, readValue: _readMotion)  MotionLevel motion, @JsonKey(unknownEnumValue: DisplayDensity.comfort)  DisplayDensity density,  bool fullScreen,  bool hapticFeedback,  bool speedColouredGauge)?  $default,) {final _that = this;
switch (_that) {
case _UiPreferences() when $default != null:
return $default(_that.textScale,_that.reduceMotion,_that.motion,_that.density,_that.fullScreen,_that.hapticFeedback,_that.speedColouredGauge);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UiPreferences extends UiPreferences {
  const _UiPreferences({this.textScale = 1.0, this.reduceMotion = false, @JsonKey(unknownEnumValue: MotionLevel.full, readValue: _readMotion) this.motion = MotionLevel.full, @JsonKey(unknownEnumValue: DisplayDensity.comfort) this.density = DisplayDensity.comfort, this.fullScreen = true, this.hapticFeedback = true, this.speedColouredGauge = true}): super._();
  factory _UiPreferences.fromJson(Map<String, dynamic> json) => _$UiPreferencesFromJson(json);

/// Extra text scale on top of the OS setting, for distance viewing.
@override@JsonKey() final  double textScale;
@override@JsonKey() final  bool reduceMotion;
@override@JsonKey(unknownEnumValue: MotionLevel.full, readValue: _readMotion) final  MotionLevel motion;
@override@JsonKey(unknownEnumValue: DisplayDensity.comfort) final  DisplayDensity density;
@override@JsonKey() final  bool fullScreen;
@override@JsonKey() final  bool hapticFeedback;
/// Colours the Home gauge by real acceleration (Ion steady, amber speeding up).
@override@JsonKey() final  bool speedColouredGauge;

/// Create a copy of UiPreferences
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UiPreferencesCopyWith<_UiPreferences> get copyWith => __$UiPreferencesCopyWithImpl<_UiPreferences>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UiPreferencesToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UiPreferences&&(identical(other.textScale, textScale) || other.textScale == textScale)&&(identical(other.reduceMotion, reduceMotion) || other.reduceMotion == reduceMotion)&&(identical(other.motion, motion) || other.motion == motion)&&(identical(other.density, density) || other.density == density)&&(identical(other.fullScreen, fullScreen) || other.fullScreen == fullScreen)&&(identical(other.hapticFeedback, hapticFeedback) || other.hapticFeedback == hapticFeedback)&&(identical(other.speedColouredGauge, speedColouredGauge) || other.speedColouredGauge == speedColouredGauge));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,textScale,reduceMotion,motion,density,fullScreen,hapticFeedback,speedColouredGauge);

@override
String toString() {
  return 'UiPreferences(textScale: $textScale, reduceMotion: $reduceMotion, motion: $motion, density: $density, fullScreen: $fullScreen, hapticFeedback: $hapticFeedback, speedColouredGauge: $speedColouredGauge)';
}


}

/// @nodoc
abstract mixin class _$UiPreferencesCopyWith<$Res> implements $UiPreferencesCopyWith<$Res> {
  factory _$UiPreferencesCopyWith(_UiPreferences value, $Res Function(_UiPreferences) _then) = __$UiPreferencesCopyWithImpl;
@override @useResult
$Res call({
 double textScale, bool reduceMotion,@JsonKey(unknownEnumValue: MotionLevel.full, readValue: _readMotion) MotionLevel motion,@JsonKey(unknownEnumValue: DisplayDensity.comfort) DisplayDensity density, bool fullScreen, bool hapticFeedback, bool speedColouredGauge
});




}
/// @nodoc
class __$UiPreferencesCopyWithImpl<$Res>
    implements _$UiPreferencesCopyWith<$Res> {
  __$UiPreferencesCopyWithImpl(this._self, this._then);

  final _UiPreferences _self;
  final $Res Function(_UiPreferences) _then;

/// Create a copy of UiPreferences
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? textScale = null,Object? reduceMotion = null,Object? motion = null,Object? density = null,Object? fullScreen = null,Object? hapticFeedback = null,Object? speedColouredGauge = null,}) {
  return _then(_UiPreferences(
textScale: null == textScale ? _self.textScale : textScale // ignore: cast_nullable_to_non_nullable
as double,reduceMotion: null == reduceMotion ? _self.reduceMotion : reduceMotion // ignore: cast_nullable_to_non_nullable
as bool,motion: null == motion ? _self.motion : motion // ignore: cast_nullable_to_non_nullable
as MotionLevel,density: null == density ? _self.density : density // ignore: cast_nullable_to_non_nullable
as DisplayDensity,fullScreen: null == fullScreen ? _self.fullScreen : fullScreen // ignore: cast_nullable_to_non_nullable
as bool,hapticFeedback: null == hapticFeedback ? _self.hapticFeedback : hapticFeedback // ignore: cast_nullable_to_non_nullable
as bool,speedColouredGauge: null == speedColouredGauge ? _self.speedColouredGauge : speedColouredGauge // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$FavoriteAppsPreferences {

/// Shortcut ids in display order: `module:<name>` for built-in modules
/// (see `FeatureDestination`) or a platform app identifier (Android
/// package name) once the apps module can launch installed apps.
/// Empty means the default favorites.
 List<String> get appIds;
/// Create a copy of FavoriteAppsPreferences
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FavoriteAppsPreferencesCopyWith<FavoriteAppsPreferences> get copyWith => _$FavoriteAppsPreferencesCopyWithImpl<FavoriteAppsPreferences>(this as FavoriteAppsPreferences, _$identity);

  /// Serializes this FavoriteAppsPreferences to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FavoriteAppsPreferences&&const DeepCollectionEquality().equals(other.appIds, appIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(appIds));

@override
String toString() {
  return 'FavoriteAppsPreferences(appIds: $appIds)';
}


}

/// @nodoc
abstract mixin class $FavoriteAppsPreferencesCopyWith<$Res>  {
  factory $FavoriteAppsPreferencesCopyWith(FavoriteAppsPreferences value, $Res Function(FavoriteAppsPreferences) _then) = _$FavoriteAppsPreferencesCopyWithImpl;
@useResult
$Res call({
 List<String> appIds
});




}
/// @nodoc
class _$FavoriteAppsPreferencesCopyWithImpl<$Res>
    implements $FavoriteAppsPreferencesCopyWith<$Res> {
  _$FavoriteAppsPreferencesCopyWithImpl(this._self, this._then);

  final FavoriteAppsPreferences _self;
  final $Res Function(FavoriteAppsPreferences) _then;

/// Create a copy of FavoriteAppsPreferences
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? appIds = null,}) {
  return _then(_self.copyWith(
appIds: null == appIds ? _self.appIds : appIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [FavoriteAppsPreferences].
extension FavoriteAppsPreferencesPatterns on FavoriteAppsPreferences {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FavoriteAppsPreferences value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FavoriteAppsPreferences() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FavoriteAppsPreferences value)  $default,){
final _that = this;
switch (_that) {
case _FavoriteAppsPreferences():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FavoriteAppsPreferences value)?  $default,){
final _that = this;
switch (_that) {
case _FavoriteAppsPreferences() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<String> appIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FavoriteAppsPreferences() when $default != null:
return $default(_that.appIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<String> appIds)  $default,) {final _that = this;
switch (_that) {
case _FavoriteAppsPreferences():
return $default(_that.appIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<String> appIds)?  $default,) {final _that = this;
switch (_that) {
case _FavoriteAppsPreferences() when $default != null:
return $default(_that.appIds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FavoriteAppsPreferences implements FavoriteAppsPreferences {
  const _FavoriteAppsPreferences({final  List<String> appIds = const <String>[]}): _appIds = appIds;
  factory _FavoriteAppsPreferences.fromJson(Map<String, dynamic> json) => _$FavoriteAppsPreferencesFromJson(json);

/// Shortcut ids in display order: `module:<name>` for built-in modules
/// (see `FeatureDestination`) or a platform app identifier (Android
/// package name) once the apps module can launch installed apps.
/// Empty means the default favorites.
 final  List<String> _appIds;
/// Shortcut ids in display order: `module:<name>` for built-in modules
/// (see `FeatureDestination`) or a platform app identifier (Android
/// package name) once the apps module can launch installed apps.
/// Empty means the default favorites.
@override@JsonKey() List<String> get appIds {
  if (_appIds is EqualUnmodifiableListView) return _appIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_appIds);
}


/// Create a copy of FavoriteAppsPreferences
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FavoriteAppsPreferencesCopyWith<_FavoriteAppsPreferences> get copyWith => __$FavoriteAppsPreferencesCopyWithImpl<_FavoriteAppsPreferences>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FavoriteAppsPreferencesToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FavoriteAppsPreferences&&const DeepCollectionEquality().equals(other._appIds, _appIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_appIds));

@override
String toString() {
  return 'FavoriteAppsPreferences(appIds: $appIds)';
}


}

/// @nodoc
abstract mixin class _$FavoriteAppsPreferencesCopyWith<$Res> implements $FavoriteAppsPreferencesCopyWith<$Res> {
  factory _$FavoriteAppsPreferencesCopyWith(_FavoriteAppsPreferences value, $Res Function(_FavoriteAppsPreferences) _then) = __$FavoriteAppsPreferencesCopyWithImpl;
@override @useResult
$Res call({
 List<String> appIds
});




}
/// @nodoc
class __$FavoriteAppsPreferencesCopyWithImpl<$Res>
    implements _$FavoriteAppsPreferencesCopyWith<$Res> {
  __$FavoriteAppsPreferencesCopyWithImpl(this._self, this._then);

  final _FavoriteAppsPreferences _self;
  final $Res Function(_FavoriteAppsPreferences) _then;

/// Create a copy of FavoriteAppsPreferences
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? appIds = null,}) {
  return _then(_FavoriteAppsPreferences(
appIds: null == appIds ? _self._appIds : appIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$GeneralSettings {

@JsonKey(unknownEnumValue: UnitSystem.metric) UnitSystem get units; bool get keepScreenOn; int get screenSaverTimeoutSeconds;@JsonKey(unknownEnumValue: SpeedSource.auto) SpeedSource get speedSource;/// BCP-47 tag, `null` follows the system locale.
 String? get localeTag;/// The maps app addresses and searches are handed to.
@JsonKey(unknownEnumValue: MapsApp.googleMaps) MapsApp get mapsApp;
/// Create a copy of GeneralSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GeneralSettingsCopyWith<GeneralSettings> get copyWith => _$GeneralSettingsCopyWithImpl<GeneralSettings>(this as GeneralSettings, _$identity);

  /// Serializes this GeneralSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GeneralSettings&&(identical(other.units, units) || other.units == units)&&(identical(other.keepScreenOn, keepScreenOn) || other.keepScreenOn == keepScreenOn)&&(identical(other.screenSaverTimeoutSeconds, screenSaverTimeoutSeconds) || other.screenSaverTimeoutSeconds == screenSaverTimeoutSeconds)&&(identical(other.speedSource, speedSource) || other.speedSource == speedSource)&&(identical(other.localeTag, localeTag) || other.localeTag == localeTag)&&(identical(other.mapsApp, mapsApp) || other.mapsApp == mapsApp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,units,keepScreenOn,screenSaverTimeoutSeconds,speedSource,localeTag,mapsApp);

@override
String toString() {
  return 'GeneralSettings(units: $units, keepScreenOn: $keepScreenOn, screenSaverTimeoutSeconds: $screenSaverTimeoutSeconds, speedSource: $speedSource, localeTag: $localeTag, mapsApp: $mapsApp)';
}


}

/// @nodoc
abstract mixin class $GeneralSettingsCopyWith<$Res>  {
  factory $GeneralSettingsCopyWith(GeneralSettings value, $Res Function(GeneralSettings) _then) = _$GeneralSettingsCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: UnitSystem.metric) UnitSystem units, bool keepScreenOn, int screenSaverTimeoutSeconds,@JsonKey(unknownEnumValue: SpeedSource.auto) SpeedSource speedSource, String? localeTag,@JsonKey(unknownEnumValue: MapsApp.googleMaps) MapsApp mapsApp
});




}
/// @nodoc
class _$GeneralSettingsCopyWithImpl<$Res>
    implements $GeneralSettingsCopyWith<$Res> {
  _$GeneralSettingsCopyWithImpl(this._self, this._then);

  final GeneralSettings _self;
  final $Res Function(GeneralSettings) _then;

/// Create a copy of GeneralSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? units = null,Object? keepScreenOn = null,Object? screenSaverTimeoutSeconds = null,Object? speedSource = null,Object? localeTag = freezed,Object? mapsApp = null,}) {
  return _then(_self.copyWith(
units: null == units ? _self.units : units // ignore: cast_nullable_to_non_nullable
as UnitSystem,keepScreenOn: null == keepScreenOn ? _self.keepScreenOn : keepScreenOn // ignore: cast_nullable_to_non_nullable
as bool,screenSaverTimeoutSeconds: null == screenSaverTimeoutSeconds ? _self.screenSaverTimeoutSeconds : screenSaverTimeoutSeconds // ignore: cast_nullable_to_non_nullable
as int,speedSource: null == speedSource ? _self.speedSource : speedSource // ignore: cast_nullable_to_non_nullable
as SpeedSource,localeTag: freezed == localeTag ? _self.localeTag : localeTag // ignore: cast_nullable_to_non_nullable
as String?,mapsApp: null == mapsApp ? _self.mapsApp : mapsApp // ignore: cast_nullable_to_non_nullable
as MapsApp,
  ));
}

}


/// Adds pattern-matching-related methods to [GeneralSettings].
extension GeneralSettingsPatterns on GeneralSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GeneralSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GeneralSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GeneralSettings value)  $default,){
final _that = this;
switch (_that) {
case _GeneralSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GeneralSettings value)?  $default,){
final _that = this;
switch (_that) {
case _GeneralSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: UnitSystem.metric)  UnitSystem units,  bool keepScreenOn,  int screenSaverTimeoutSeconds, @JsonKey(unknownEnumValue: SpeedSource.auto)  SpeedSource speedSource,  String? localeTag, @JsonKey(unknownEnumValue: MapsApp.googleMaps)  MapsApp mapsApp)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GeneralSettings() when $default != null:
return $default(_that.units,_that.keepScreenOn,_that.screenSaverTimeoutSeconds,_that.speedSource,_that.localeTag,_that.mapsApp);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: UnitSystem.metric)  UnitSystem units,  bool keepScreenOn,  int screenSaverTimeoutSeconds, @JsonKey(unknownEnumValue: SpeedSource.auto)  SpeedSource speedSource,  String? localeTag, @JsonKey(unknownEnumValue: MapsApp.googleMaps)  MapsApp mapsApp)  $default,) {final _that = this;
switch (_that) {
case _GeneralSettings():
return $default(_that.units,_that.keepScreenOn,_that.screenSaverTimeoutSeconds,_that.speedSource,_that.localeTag,_that.mapsApp);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(unknownEnumValue: UnitSystem.metric)  UnitSystem units,  bool keepScreenOn,  int screenSaverTimeoutSeconds, @JsonKey(unknownEnumValue: SpeedSource.auto)  SpeedSource speedSource,  String? localeTag, @JsonKey(unknownEnumValue: MapsApp.googleMaps)  MapsApp mapsApp)?  $default,) {final _that = this;
switch (_that) {
case _GeneralSettings() when $default != null:
return $default(_that.units,_that.keepScreenOn,_that.screenSaverTimeoutSeconds,_that.speedSource,_that.localeTag,_that.mapsApp);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GeneralSettings implements GeneralSettings {
  const _GeneralSettings({@JsonKey(unknownEnumValue: UnitSystem.metric) this.units = UnitSystem.metric, this.keepScreenOn = true, this.screenSaverTimeoutSeconds = 300, @JsonKey(unknownEnumValue: SpeedSource.auto) this.speedSource = SpeedSource.auto, this.localeTag, @JsonKey(unknownEnumValue: MapsApp.googleMaps) this.mapsApp = MapsApp.googleMaps});
  factory _GeneralSettings.fromJson(Map<String, dynamic> json) => _$GeneralSettingsFromJson(json);

@override@JsonKey(unknownEnumValue: UnitSystem.metric) final  UnitSystem units;
@override@JsonKey() final  bool keepScreenOn;
@override@JsonKey() final  int screenSaverTimeoutSeconds;
@override@JsonKey(unknownEnumValue: SpeedSource.auto) final  SpeedSource speedSource;
/// BCP-47 tag, `null` follows the system locale.
@override final  String? localeTag;
/// The maps app addresses and searches are handed to.
@override@JsonKey(unknownEnumValue: MapsApp.googleMaps) final  MapsApp mapsApp;

/// Create a copy of GeneralSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GeneralSettingsCopyWith<_GeneralSettings> get copyWith => __$GeneralSettingsCopyWithImpl<_GeneralSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GeneralSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _GeneralSettings&&(identical(other.units, units) || other.units == units)&&(identical(other.keepScreenOn, keepScreenOn) || other.keepScreenOn == keepScreenOn)&&(identical(other.screenSaverTimeoutSeconds, screenSaverTimeoutSeconds) || other.screenSaverTimeoutSeconds == screenSaverTimeoutSeconds)&&(identical(other.speedSource, speedSource) || other.speedSource == speedSource)&&(identical(other.localeTag, localeTag) || other.localeTag == localeTag)&&(identical(other.mapsApp, mapsApp) || other.mapsApp == mapsApp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,units,keepScreenOn,screenSaverTimeoutSeconds,speedSource,localeTag,mapsApp);

@override
String toString() {
  return 'GeneralSettings(units: $units, keepScreenOn: $keepScreenOn, screenSaverTimeoutSeconds: $screenSaverTimeoutSeconds, speedSource: $speedSource, localeTag: $localeTag, mapsApp: $mapsApp)';
}


}

/// @nodoc
abstract mixin class _$GeneralSettingsCopyWith<$Res> implements $GeneralSettingsCopyWith<$Res> {
  factory _$GeneralSettingsCopyWith(_GeneralSettings value, $Res Function(_GeneralSettings) _then) = __$GeneralSettingsCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: UnitSystem.metric) UnitSystem units, bool keepScreenOn, int screenSaverTimeoutSeconds,@JsonKey(unknownEnumValue: SpeedSource.auto) SpeedSource speedSource, String? localeTag,@JsonKey(unknownEnumValue: MapsApp.googleMaps) MapsApp mapsApp
});




}
/// @nodoc
class __$GeneralSettingsCopyWithImpl<$Res>
    implements _$GeneralSettingsCopyWith<$Res> {
  __$GeneralSettingsCopyWithImpl(this._self, this._then);

  final _GeneralSettings _self;
  final $Res Function(_GeneralSettings) _then;

/// Create a copy of GeneralSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? units = null,Object? keepScreenOn = null,Object? screenSaverTimeoutSeconds = null,Object? speedSource = null,Object? localeTag = freezed,Object? mapsApp = null,}) {
  return _then(_GeneralSettings(
units: null == units ? _self.units : units // ignore: cast_nullable_to_non_nullable
as UnitSystem,keepScreenOn: null == keepScreenOn ? _self.keepScreenOn : keepScreenOn // ignore: cast_nullable_to_non_nullable
as bool,screenSaverTimeoutSeconds: null == screenSaverTimeoutSeconds ? _self.screenSaverTimeoutSeconds : screenSaverTimeoutSeconds // ignore: cast_nullable_to_non_nullable
as int,speedSource: null == speedSource ? _self.speedSource : speedSource // ignore: cast_nullable_to_non_nullable
as SpeedSource,localeTag: freezed == localeTag ? _self.localeTag : localeTag // ignore: cast_nullable_to_non_nullable
as String?,mapsApp: null == mapsApp ? _self.mapsApp : mapsApp // ignore: cast_nullable_to_non_nullable
as MapsApp,
  ));
}


}

/// @nodoc
mixin _$AppSettings {

 ThemePreferences get theme; DashboardPreferences get dashboard; UiPreferences get ui; FavoriteAppsPreferences get favoriteApps; GeneralSettings get general;
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppSettingsCopyWith<AppSettings> get copyWith => _$AppSettingsCopyWithImpl<AppSettings>(this as AppSettings, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppSettings&&(identical(other.theme, theme) || other.theme == theme)&&(identical(other.dashboard, dashboard) || other.dashboard == dashboard)&&(identical(other.ui, ui) || other.ui == ui)&&(identical(other.favoriteApps, favoriteApps) || other.favoriteApps == favoriteApps)&&(identical(other.general, general) || other.general == general));
}


@override
int get hashCode => Object.hash(runtimeType,theme,dashboard,ui,favoriteApps,general);

@override
String toString() {
  return 'AppSettings(theme: $theme, dashboard: $dashboard, ui: $ui, favoriteApps: $favoriteApps, general: $general)';
}


}

/// @nodoc
abstract mixin class $AppSettingsCopyWith<$Res>  {
  factory $AppSettingsCopyWith(AppSettings value, $Res Function(AppSettings) _then) = _$AppSettingsCopyWithImpl;
@useResult
$Res call({
 ThemePreferences theme, DashboardPreferences dashboard, UiPreferences ui, FavoriteAppsPreferences favoriteApps, GeneralSettings general
});


$ThemePreferencesCopyWith<$Res> get theme;$DashboardPreferencesCopyWith<$Res> get dashboard;$UiPreferencesCopyWith<$Res> get ui;$FavoriteAppsPreferencesCopyWith<$Res> get favoriteApps;$GeneralSettingsCopyWith<$Res> get general;

}
/// @nodoc
class _$AppSettingsCopyWithImpl<$Res>
    implements $AppSettingsCopyWith<$Res> {
  _$AppSettingsCopyWithImpl(this._self, this._then);

  final AppSettings _self;
  final $Res Function(AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? theme = null,Object? dashboard = null,Object? ui = null,Object? favoriteApps = null,Object? general = null,}) {
  return _then(_self.copyWith(
theme: null == theme ? _self.theme : theme // ignore: cast_nullable_to_non_nullable
as ThemePreferences,dashboard: null == dashboard ? _self.dashboard : dashboard // ignore: cast_nullable_to_non_nullable
as DashboardPreferences,ui: null == ui ? _self.ui : ui // ignore: cast_nullable_to_non_nullable
as UiPreferences,favoriteApps: null == favoriteApps ? _self.favoriteApps : favoriteApps // ignore: cast_nullable_to_non_nullable
as FavoriteAppsPreferences,general: null == general ? _self.general : general // ignore: cast_nullable_to_non_nullable
as GeneralSettings,
  ));
}
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ThemePreferencesCopyWith<$Res> get theme {
  
  return $ThemePreferencesCopyWith<$Res>(_self.theme, (value) {
    return _then(_self.copyWith(theme: value));
  });
}/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DashboardPreferencesCopyWith<$Res> get dashboard {
  
  return $DashboardPreferencesCopyWith<$Res>(_self.dashboard, (value) {
    return _then(_self.copyWith(dashboard: value));
  });
}/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UiPreferencesCopyWith<$Res> get ui {
  
  return $UiPreferencesCopyWith<$Res>(_self.ui, (value) {
    return _then(_self.copyWith(ui: value));
  });
}/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FavoriteAppsPreferencesCopyWith<$Res> get favoriteApps {
  
  return $FavoriteAppsPreferencesCopyWith<$Res>(_self.favoriteApps, (value) {
    return _then(_self.copyWith(favoriteApps: value));
  });
}/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GeneralSettingsCopyWith<$Res> get general {
  
  return $GeneralSettingsCopyWith<$Res>(_self.general, (value) {
    return _then(_self.copyWith(general: value));
  });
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ThemePreferences theme,  DashboardPreferences dashboard,  UiPreferences ui,  FavoriteAppsPreferences favoriteApps,  GeneralSettings general)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.theme,_that.dashboard,_that.ui,_that.favoriteApps,_that.general);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ThemePreferences theme,  DashboardPreferences dashboard,  UiPreferences ui,  FavoriteAppsPreferences favoriteApps,  GeneralSettings general)  $default,) {final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that.theme,_that.dashboard,_that.ui,_that.favoriteApps,_that.general);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ThemePreferences theme,  DashboardPreferences dashboard,  UiPreferences ui,  FavoriteAppsPreferences favoriteApps,  GeneralSettings general)?  $default,) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.theme,_that.dashboard,_that.ui,_that.favoriteApps,_that.general);case _:
  return null;

}
}

}

/// @nodoc


class _AppSettings implements AppSettings {
  const _AppSettings({this.theme = const ThemePreferences(), this.dashboard = const DashboardPreferences(), this.ui = const UiPreferences(), this.favoriteApps = const FavoriteAppsPreferences(), this.general = const GeneralSettings()});
  

@override@JsonKey() final  ThemePreferences theme;
@override@JsonKey() final  DashboardPreferences dashboard;
@override@JsonKey() final  UiPreferences ui;
@override@JsonKey() final  FavoriteAppsPreferences favoriteApps;
@override@JsonKey() final  GeneralSettings general;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppSettingsCopyWith<_AppSettings> get copyWith => __$AppSettingsCopyWithImpl<_AppSettings>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppSettings&&(identical(other.theme, theme) || other.theme == theme)&&(identical(other.dashboard, dashboard) || other.dashboard == dashboard)&&(identical(other.ui, ui) || other.ui == ui)&&(identical(other.favoriteApps, favoriteApps) || other.favoriteApps == favoriteApps)&&(identical(other.general, general) || other.general == general));
}


@override
int get hashCode => Object.hash(runtimeType,theme,dashboard,ui,favoriteApps,general);

@override
String toString() {
  return 'AppSettings(theme: $theme, dashboard: $dashboard, ui: $ui, favoriteApps: $favoriteApps, general: $general)';
}


}

/// @nodoc
abstract mixin class _$AppSettingsCopyWith<$Res> implements $AppSettingsCopyWith<$Res> {
  factory _$AppSettingsCopyWith(_AppSettings value, $Res Function(_AppSettings) _then) = __$AppSettingsCopyWithImpl;
@override @useResult
$Res call({
 ThemePreferences theme, DashboardPreferences dashboard, UiPreferences ui, FavoriteAppsPreferences favoriteApps, GeneralSettings general
});


@override $ThemePreferencesCopyWith<$Res> get theme;@override $DashboardPreferencesCopyWith<$Res> get dashboard;@override $UiPreferencesCopyWith<$Res> get ui;@override $FavoriteAppsPreferencesCopyWith<$Res> get favoriteApps;@override $GeneralSettingsCopyWith<$Res> get general;

}
/// @nodoc
class __$AppSettingsCopyWithImpl<$Res>
    implements _$AppSettingsCopyWith<$Res> {
  __$AppSettingsCopyWithImpl(this._self, this._then);

  final _AppSettings _self;
  final $Res Function(_AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? theme = null,Object? dashboard = null,Object? ui = null,Object? favoriteApps = null,Object? general = null,}) {
  return _then(_AppSettings(
theme: null == theme ? _self.theme : theme // ignore: cast_nullable_to_non_nullable
as ThemePreferences,dashboard: null == dashboard ? _self.dashboard : dashboard // ignore: cast_nullable_to_non_nullable
as DashboardPreferences,ui: null == ui ? _self.ui : ui // ignore: cast_nullable_to_non_nullable
as UiPreferences,favoriteApps: null == favoriteApps ? _self.favoriteApps : favoriteApps // ignore: cast_nullable_to_non_nullable
as FavoriteAppsPreferences,general: null == general ? _self.general : general // ignore: cast_nullable_to_non_nullable
as GeneralSettings,
  ));
}

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ThemePreferencesCopyWith<$Res> get theme {
  
  return $ThemePreferencesCopyWith<$Res>(_self.theme, (value) {
    return _then(_self.copyWith(theme: value));
  });
}/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DashboardPreferencesCopyWith<$Res> get dashboard {
  
  return $DashboardPreferencesCopyWith<$Res>(_self.dashboard, (value) {
    return _then(_self.copyWith(dashboard: value));
  });
}/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UiPreferencesCopyWith<$Res> get ui {
  
  return $UiPreferencesCopyWith<$Res>(_self.ui, (value) {
    return _then(_self.copyWith(ui: value));
  });
}/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FavoriteAppsPreferencesCopyWith<$Res> get favoriteApps {
  
  return $FavoriteAppsPreferencesCopyWith<$Res>(_self.favoriteApps, (value) {
    return _then(_self.copyWith(favoriteApps: value));
  });
}/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GeneralSettingsCopyWith<$Res> get general {
  
  return $GeneralSettingsCopyWith<$Res>(_self.general, (value) {
    return _then(_self.copyWith(general: value));
  });
}
}

// dart format on
