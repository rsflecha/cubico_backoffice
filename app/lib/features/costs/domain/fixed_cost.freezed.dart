// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fixed_cost.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FixedCost {

 int get id; String get name; double get monthlyValue;// € por mês
// primeiro mês em que se paga (dia 1)
@JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) DateTime get startMonth;// último mês em que se paga (dia 1); null = ainda se paga
@JsonKey(fromJson: dateOnlyFromJsonOrNull, toJson: dateOnlyToJsonOrNull) DateTime? get endMonth;// false enquanto o Rui não confirmou as datas
 bool get datesConfirmed;
/// Create a copy of FixedCost
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FixedCostCopyWith<FixedCost> get copyWith => _$FixedCostCopyWithImpl<FixedCost>(this as FixedCost, _$identity);

  /// Serializes this FixedCost to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FixedCost&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.monthlyValue, monthlyValue) || other.monthlyValue == monthlyValue)&&(identical(other.startMonth, startMonth) || other.startMonth == startMonth)&&(identical(other.endMonth, endMonth) || other.endMonth == endMonth)&&(identical(other.datesConfirmed, datesConfirmed) || other.datesConfirmed == datesConfirmed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,monthlyValue,startMonth,endMonth,datesConfirmed);

@override
String toString() {
  return 'FixedCost(id: $id, name: $name, monthlyValue: $monthlyValue, startMonth: $startMonth, endMonth: $endMonth, datesConfirmed: $datesConfirmed)';
}


}

/// @nodoc
abstract mixin class $FixedCostCopyWith<$Res>  {
  factory $FixedCostCopyWith(FixedCost value, $Res Function(FixedCost) _then) = _$FixedCostCopyWithImpl;
@useResult
$Res call({
 int id, String name, double monthlyValue,@JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) DateTime startMonth,@JsonKey(fromJson: dateOnlyFromJsonOrNull, toJson: dateOnlyToJsonOrNull) DateTime? endMonth, bool datesConfirmed
});




}
/// @nodoc
class _$FixedCostCopyWithImpl<$Res>
    implements $FixedCostCopyWith<$Res> {
  _$FixedCostCopyWithImpl(this._self, this._then);

  final FixedCost _self;
  final $Res Function(FixedCost) _then;

/// Create a copy of FixedCost
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? monthlyValue = null,Object? startMonth = null,Object? endMonth = freezed,Object? datesConfirmed = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,monthlyValue: null == monthlyValue ? _self.monthlyValue : monthlyValue // ignore: cast_nullable_to_non_nullable
as double,startMonth: null == startMonth ? _self.startMonth : startMonth // ignore: cast_nullable_to_non_nullable
as DateTime,endMonth: freezed == endMonth ? _self.endMonth : endMonth // ignore: cast_nullable_to_non_nullable
as DateTime?,datesConfirmed: null == datesConfirmed ? _self.datesConfirmed : datesConfirmed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [FixedCost].
extension FixedCostPatterns on FixedCost {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FixedCost value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FixedCost() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FixedCost value)  $default,){
final _that = this;
switch (_that) {
case _FixedCost():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FixedCost value)?  $default,){
final _that = this;
switch (_that) {
case _FixedCost() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String name,  double monthlyValue, @JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson)  DateTime startMonth, @JsonKey(fromJson: dateOnlyFromJsonOrNull, toJson: dateOnlyToJsonOrNull)  DateTime? endMonth,  bool datesConfirmed)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FixedCost() when $default != null:
return $default(_that.id,_that.name,_that.monthlyValue,_that.startMonth,_that.endMonth,_that.datesConfirmed);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String name,  double monthlyValue, @JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson)  DateTime startMonth, @JsonKey(fromJson: dateOnlyFromJsonOrNull, toJson: dateOnlyToJsonOrNull)  DateTime? endMonth,  bool datesConfirmed)  $default,) {final _that = this;
switch (_that) {
case _FixedCost():
return $default(_that.id,_that.name,_that.monthlyValue,_that.startMonth,_that.endMonth,_that.datesConfirmed);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String name,  double monthlyValue, @JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson)  DateTime startMonth, @JsonKey(fromJson: dateOnlyFromJsonOrNull, toJson: dateOnlyToJsonOrNull)  DateTime? endMonth,  bool datesConfirmed)?  $default,) {final _that = this;
switch (_that) {
case _FixedCost() when $default != null:
return $default(_that.id,_that.name,_that.monthlyValue,_that.startMonth,_that.endMonth,_that.datesConfirmed);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FixedCost extends FixedCost {
  const _FixedCost({required this.id, required this.name, required this.monthlyValue, @JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) required this.startMonth, @JsonKey(fromJson: dateOnlyFromJsonOrNull, toJson: dateOnlyToJsonOrNull) this.endMonth, this.datesConfirmed = false}): super._();
  factory _FixedCost.fromJson(Map<String, dynamic> json) => _$FixedCostFromJson(json);

@override final  int id;
@override final  String name;
@override final  double monthlyValue;
// € por mês
// primeiro mês em que se paga (dia 1)
@override@JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) final  DateTime startMonth;
// último mês em que se paga (dia 1); null = ainda se paga
@override@JsonKey(fromJson: dateOnlyFromJsonOrNull, toJson: dateOnlyToJsonOrNull) final  DateTime? endMonth;
// false enquanto o Rui não confirmou as datas
@override@JsonKey() final  bool datesConfirmed;

/// Create a copy of FixedCost
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FixedCostCopyWith<_FixedCost> get copyWith => __$FixedCostCopyWithImpl<_FixedCost>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FixedCostToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FixedCost&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.monthlyValue, monthlyValue) || other.monthlyValue == monthlyValue)&&(identical(other.startMonth, startMonth) || other.startMonth == startMonth)&&(identical(other.endMonth, endMonth) || other.endMonth == endMonth)&&(identical(other.datesConfirmed, datesConfirmed) || other.datesConfirmed == datesConfirmed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,monthlyValue,startMonth,endMonth,datesConfirmed);

@override
String toString() {
  return 'FixedCost(id: $id, name: $name, monthlyValue: $monthlyValue, startMonth: $startMonth, endMonth: $endMonth, datesConfirmed: $datesConfirmed)';
}


}

/// @nodoc
abstract mixin class _$FixedCostCopyWith<$Res> implements $FixedCostCopyWith<$Res> {
  factory _$FixedCostCopyWith(_FixedCost value, $Res Function(_FixedCost) _then) = __$FixedCostCopyWithImpl;
@override @useResult
$Res call({
 int id, String name, double monthlyValue,@JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) DateTime startMonth,@JsonKey(fromJson: dateOnlyFromJsonOrNull, toJson: dateOnlyToJsonOrNull) DateTime? endMonth, bool datesConfirmed
});




}
/// @nodoc
class __$FixedCostCopyWithImpl<$Res>
    implements _$FixedCostCopyWith<$Res> {
  __$FixedCostCopyWithImpl(this._self, this._then);

  final _FixedCost _self;
  final $Res Function(_FixedCost) _then;

/// Create a copy of FixedCost
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? monthlyValue = null,Object? startMonth = null,Object? endMonth = freezed,Object? datesConfirmed = null,}) {
  return _then(_FixedCost(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,monthlyValue: null == monthlyValue ? _self.monthlyValue : monthlyValue // ignore: cast_nullable_to_non_nullable
as double,startMonth: null == startMonth ? _self.startMonth : startMonth // ignore: cast_nullable_to_non_nullable
as DateTime,endMonth: freezed == endMonth ? _self.endMonth : endMonth // ignore: cast_nullable_to_non_nullable
as DateTime?,datesConfirmed: null == datesConfirmed ? _self.datesConfirmed : datesConfirmed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
