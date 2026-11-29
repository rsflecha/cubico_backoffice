// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'investment_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$InvestedBreakdown {

 double get total; double get filament; double get component; double get other;// os descontos das compras (migração 017): já tirados ao total, à parte dos tipos
 double get discount;
/// Create a copy of InvestedBreakdown
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InvestedBreakdownCopyWith<InvestedBreakdown> get copyWith => _$InvestedBreakdownCopyWithImpl<InvestedBreakdown>(this as InvestedBreakdown, _$identity);

  /// Serializes this InvestedBreakdown to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InvestedBreakdown&&(identical(other.total, total) || other.total == total)&&(identical(other.filament, filament) || other.filament == filament)&&(identical(other.component, component) || other.component == component)&&(identical(other.other, this.other) || other.other == this.other)&&(identical(other.discount, discount) || other.discount == discount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,total,filament,component,other,discount);

@override
String toString() {
  return 'InvestedBreakdown(total: $total, filament: $filament, component: $component, other: $other, discount: $discount)';
}


}

/// @nodoc
abstract mixin class $InvestedBreakdownCopyWith<$Res>  {
  factory $InvestedBreakdownCopyWith(InvestedBreakdown value, $Res Function(InvestedBreakdown) _then) = _$InvestedBreakdownCopyWithImpl;
@useResult
$Res call({
 double total, double filament, double component, double other, double discount
});




}
/// @nodoc
class _$InvestedBreakdownCopyWithImpl<$Res>
    implements $InvestedBreakdownCopyWith<$Res> {
  _$InvestedBreakdownCopyWithImpl(this._self, this._then);

  final InvestedBreakdown _self;
  final $Res Function(InvestedBreakdown) _then;

/// Create a copy of InvestedBreakdown
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? total = null,Object? filament = null,Object? component = null,Object? other = null,Object? discount = null,}) {
  return _then(_self.copyWith(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as double,filament: null == filament ? _self.filament : filament // ignore: cast_nullable_to_non_nullable
as double,component: null == component ? _self.component : component // ignore: cast_nullable_to_non_nullable
as double,other: null == other ? _self.other : other // ignore: cast_nullable_to_non_nullable
as double,discount: null == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [InvestedBreakdown].
extension InvestedBreakdownPatterns on InvestedBreakdown {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InvestedBreakdown value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InvestedBreakdown() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InvestedBreakdown value)  $default,){
final _that = this;
switch (_that) {
case _InvestedBreakdown():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InvestedBreakdown value)?  $default,){
final _that = this;
switch (_that) {
case _InvestedBreakdown() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double total,  double filament,  double component,  double other,  double discount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InvestedBreakdown() when $default != null:
return $default(_that.total,_that.filament,_that.component,_that.other,_that.discount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double total,  double filament,  double component,  double other,  double discount)  $default,) {final _that = this;
switch (_that) {
case _InvestedBreakdown():
return $default(_that.total,_that.filament,_that.component,_that.other,_that.discount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double total,  double filament,  double component,  double other,  double discount)?  $default,) {final _that = this;
switch (_that) {
case _InvestedBreakdown() when $default != null:
return $default(_that.total,_that.filament,_that.component,_that.other,_that.discount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _InvestedBreakdown implements InvestedBreakdown {
  const _InvestedBreakdown({required this.total, required this.filament, required this.component, required this.other, this.discount = 0});
  factory _InvestedBreakdown.fromJson(Map<String, dynamic> json) => _$InvestedBreakdownFromJson(json);

@override final  double total;
@override final  double filament;
@override final  double component;
@override final  double other;
// os descontos das compras (migração 017): já tirados ao total, à parte dos tipos
@override@JsonKey() final  double discount;

/// Create a copy of InvestedBreakdown
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InvestedBreakdownCopyWith<_InvestedBreakdown> get copyWith => __$InvestedBreakdownCopyWithImpl<_InvestedBreakdown>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InvestedBreakdownToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InvestedBreakdown&&(identical(other.total, total) || other.total == total)&&(identical(other.filament, filament) || other.filament == filament)&&(identical(other.component, component) || other.component == component)&&(identical(other.other, this.other) || other.other == this.other)&&(identical(other.discount, discount) || other.discount == discount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,total,filament,component,other,discount);

@override
String toString() {
  return 'InvestedBreakdown(total: $total, filament: $filament, component: $component, other: $other, discount: $discount)';
}


}

/// @nodoc
abstract mixin class _$InvestedBreakdownCopyWith<$Res> implements $InvestedBreakdownCopyWith<$Res> {
  factory _$InvestedBreakdownCopyWith(_InvestedBreakdown value, $Res Function(_InvestedBreakdown) _then) = __$InvestedBreakdownCopyWithImpl;
@override @useResult
$Res call({
 double total, double filament, double component, double other, double discount
});




}
/// @nodoc
class __$InvestedBreakdownCopyWithImpl<$Res>
    implements _$InvestedBreakdownCopyWith<$Res> {
  __$InvestedBreakdownCopyWithImpl(this._self, this._then);

  final _InvestedBreakdown _self;
  final $Res Function(_InvestedBreakdown) _then;

/// Create a copy of InvestedBreakdown
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? total = null,Object? filament = null,Object? component = null,Object? other = null,Object? discount = null,}) {
  return _then(_InvestedBreakdown(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as double,filament: null == filament ? _self.filament : filament // ignore: cast_nullable_to_non_nullable
as double,component: null == component ? _self.component : component // ignore: cast_nullable_to_non_nullable
as double,other: null == other ? _self.other : other // ignore: cast_nullable_to_non_nullable
as double,discount: null == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$InvestmentWaste {

 double get boughtG; double get stockG; double get soldG; double? get grams; double? get euros; String? get reason;// "missing_adjustments" | "negative" | null
 int get filamentsMissingAdjustment; int get filamentsSoldWithoutPurchase;
/// Create a copy of InvestmentWaste
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InvestmentWasteCopyWith<InvestmentWaste> get copyWith => _$InvestmentWasteCopyWithImpl<InvestmentWaste>(this as InvestmentWaste, _$identity);

  /// Serializes this InvestmentWaste to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InvestmentWaste&&(identical(other.boughtG, boughtG) || other.boughtG == boughtG)&&(identical(other.stockG, stockG) || other.stockG == stockG)&&(identical(other.soldG, soldG) || other.soldG == soldG)&&(identical(other.grams, grams) || other.grams == grams)&&(identical(other.euros, euros) || other.euros == euros)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.filamentsMissingAdjustment, filamentsMissingAdjustment) || other.filamentsMissingAdjustment == filamentsMissingAdjustment)&&(identical(other.filamentsSoldWithoutPurchase, filamentsSoldWithoutPurchase) || other.filamentsSoldWithoutPurchase == filamentsSoldWithoutPurchase));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,boughtG,stockG,soldG,grams,euros,reason,filamentsMissingAdjustment,filamentsSoldWithoutPurchase);

@override
String toString() {
  return 'InvestmentWaste(boughtG: $boughtG, stockG: $stockG, soldG: $soldG, grams: $grams, euros: $euros, reason: $reason, filamentsMissingAdjustment: $filamentsMissingAdjustment, filamentsSoldWithoutPurchase: $filamentsSoldWithoutPurchase)';
}


}

/// @nodoc
abstract mixin class $InvestmentWasteCopyWith<$Res>  {
  factory $InvestmentWasteCopyWith(InvestmentWaste value, $Res Function(InvestmentWaste) _then) = _$InvestmentWasteCopyWithImpl;
@useResult
$Res call({
 double boughtG, double stockG, double soldG, double? grams, double? euros, String? reason, int filamentsMissingAdjustment, int filamentsSoldWithoutPurchase
});




}
/// @nodoc
class _$InvestmentWasteCopyWithImpl<$Res>
    implements $InvestmentWasteCopyWith<$Res> {
  _$InvestmentWasteCopyWithImpl(this._self, this._then);

  final InvestmentWaste _self;
  final $Res Function(InvestmentWaste) _then;

/// Create a copy of InvestmentWaste
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? boughtG = null,Object? stockG = null,Object? soldG = null,Object? grams = freezed,Object? euros = freezed,Object? reason = freezed,Object? filamentsMissingAdjustment = null,Object? filamentsSoldWithoutPurchase = null,}) {
  return _then(_self.copyWith(
boughtG: null == boughtG ? _self.boughtG : boughtG // ignore: cast_nullable_to_non_nullable
as double,stockG: null == stockG ? _self.stockG : stockG // ignore: cast_nullable_to_non_nullable
as double,soldG: null == soldG ? _self.soldG : soldG // ignore: cast_nullable_to_non_nullable
as double,grams: freezed == grams ? _self.grams : grams // ignore: cast_nullable_to_non_nullable
as double?,euros: freezed == euros ? _self.euros : euros // ignore: cast_nullable_to_non_nullable
as double?,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,filamentsMissingAdjustment: null == filamentsMissingAdjustment ? _self.filamentsMissingAdjustment : filamentsMissingAdjustment // ignore: cast_nullable_to_non_nullable
as int,filamentsSoldWithoutPurchase: null == filamentsSoldWithoutPurchase ? _self.filamentsSoldWithoutPurchase : filamentsSoldWithoutPurchase // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [InvestmentWaste].
extension InvestmentWastePatterns on InvestmentWaste {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InvestmentWaste value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InvestmentWaste() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InvestmentWaste value)  $default,){
final _that = this;
switch (_that) {
case _InvestmentWaste():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InvestmentWaste value)?  $default,){
final _that = this;
switch (_that) {
case _InvestmentWaste() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double boughtG,  double stockG,  double soldG,  double? grams,  double? euros,  String? reason,  int filamentsMissingAdjustment,  int filamentsSoldWithoutPurchase)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InvestmentWaste() when $default != null:
return $default(_that.boughtG,_that.stockG,_that.soldG,_that.grams,_that.euros,_that.reason,_that.filamentsMissingAdjustment,_that.filamentsSoldWithoutPurchase);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double boughtG,  double stockG,  double soldG,  double? grams,  double? euros,  String? reason,  int filamentsMissingAdjustment,  int filamentsSoldWithoutPurchase)  $default,) {final _that = this;
switch (_that) {
case _InvestmentWaste():
return $default(_that.boughtG,_that.stockG,_that.soldG,_that.grams,_that.euros,_that.reason,_that.filamentsMissingAdjustment,_that.filamentsSoldWithoutPurchase);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double boughtG,  double stockG,  double soldG,  double? grams,  double? euros,  String? reason,  int filamentsMissingAdjustment,  int filamentsSoldWithoutPurchase)?  $default,) {final _that = this;
switch (_that) {
case _InvestmentWaste() when $default != null:
return $default(_that.boughtG,_that.stockG,_that.soldG,_that.grams,_that.euros,_that.reason,_that.filamentsMissingAdjustment,_that.filamentsSoldWithoutPurchase);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _InvestmentWaste implements InvestmentWaste {
  const _InvestmentWaste({required this.boughtG, required this.stockG, required this.soldG, this.grams, this.euros, this.reason, this.filamentsMissingAdjustment = 0, this.filamentsSoldWithoutPurchase = 0});
  factory _InvestmentWaste.fromJson(Map<String, dynamic> json) => _$InvestmentWasteFromJson(json);

@override final  double boughtG;
@override final  double stockG;
@override final  double soldG;
@override final  double? grams;
@override final  double? euros;
@override final  String? reason;
// "missing_adjustments" | "negative" | null
@override@JsonKey() final  int filamentsMissingAdjustment;
@override@JsonKey() final  int filamentsSoldWithoutPurchase;

/// Create a copy of InvestmentWaste
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InvestmentWasteCopyWith<_InvestmentWaste> get copyWith => __$InvestmentWasteCopyWithImpl<_InvestmentWaste>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InvestmentWasteToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InvestmentWaste&&(identical(other.boughtG, boughtG) || other.boughtG == boughtG)&&(identical(other.stockG, stockG) || other.stockG == stockG)&&(identical(other.soldG, soldG) || other.soldG == soldG)&&(identical(other.grams, grams) || other.grams == grams)&&(identical(other.euros, euros) || other.euros == euros)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.filamentsMissingAdjustment, filamentsMissingAdjustment) || other.filamentsMissingAdjustment == filamentsMissingAdjustment)&&(identical(other.filamentsSoldWithoutPurchase, filamentsSoldWithoutPurchase) || other.filamentsSoldWithoutPurchase == filamentsSoldWithoutPurchase));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,boughtG,stockG,soldG,grams,euros,reason,filamentsMissingAdjustment,filamentsSoldWithoutPurchase);

@override
String toString() {
  return 'InvestmentWaste(boughtG: $boughtG, stockG: $stockG, soldG: $soldG, grams: $grams, euros: $euros, reason: $reason, filamentsMissingAdjustment: $filamentsMissingAdjustment, filamentsSoldWithoutPurchase: $filamentsSoldWithoutPurchase)';
}


}

/// @nodoc
abstract mixin class _$InvestmentWasteCopyWith<$Res> implements $InvestmentWasteCopyWith<$Res> {
  factory _$InvestmentWasteCopyWith(_InvestmentWaste value, $Res Function(_InvestmentWaste) _then) = __$InvestmentWasteCopyWithImpl;
@override @useResult
$Res call({
 double boughtG, double stockG, double soldG, double? grams, double? euros, String? reason, int filamentsMissingAdjustment, int filamentsSoldWithoutPurchase
});




}
/// @nodoc
class __$InvestmentWasteCopyWithImpl<$Res>
    implements _$InvestmentWasteCopyWith<$Res> {
  __$InvestmentWasteCopyWithImpl(this._self, this._then);

  final _InvestmentWaste _self;
  final $Res Function(_InvestmentWaste) _then;

/// Create a copy of InvestmentWaste
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? boughtG = null,Object? stockG = null,Object? soldG = null,Object? grams = freezed,Object? euros = freezed,Object? reason = freezed,Object? filamentsMissingAdjustment = null,Object? filamentsSoldWithoutPurchase = null,}) {
  return _then(_InvestmentWaste(
boughtG: null == boughtG ? _self.boughtG : boughtG // ignore: cast_nullable_to_non_nullable
as double,stockG: null == stockG ? _self.stockG : stockG // ignore: cast_nullable_to_non_nullable
as double,soldG: null == soldG ? _self.soldG : soldG // ignore: cast_nullable_to_non_nullable
as double,grams: freezed == grams ? _self.grams : grams // ignore: cast_nullable_to_non_nullable
as double?,euros: freezed == euros ? _self.euros : euros // ignore: cast_nullable_to_non_nullable
as double?,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,filamentsMissingAdjustment: null == filamentsMissingAdjustment ? _self.filamentsMissingAdjustment : filamentsMissingAdjustment // ignore: cast_nullable_to_non_nullable
as int,filamentsSoldWithoutPurchase: null == filamentsSoldWithoutPurchase ? _self.filamentsSoldWithoutPurchase : filamentsSoldWithoutPurchase // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$InvestmentSummary {

 DateTime? get since;// desde quando se conta (a compra mais antiga)
 InvestedBreakdown get invested; double get sales; double get ordersProfit; double get fixedCosts;// custos fixos com as datas por confirmar: o lucro pode estar alto enquanto houver algum
 int get fixedCostsUnconfirmed; double get profit;// lucro das encomendas − custos fixos
 double get recoveredPct;// lucro / investido, em %
 InvestmentWaste get waste;
/// Create a copy of InvestmentSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InvestmentSummaryCopyWith<InvestmentSummary> get copyWith => _$InvestmentSummaryCopyWithImpl<InvestmentSummary>(this as InvestmentSummary, _$identity);

  /// Serializes this InvestmentSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InvestmentSummary&&(identical(other.since, since) || other.since == since)&&(identical(other.invested, invested) || other.invested == invested)&&(identical(other.sales, sales) || other.sales == sales)&&(identical(other.ordersProfit, ordersProfit) || other.ordersProfit == ordersProfit)&&(identical(other.fixedCosts, fixedCosts) || other.fixedCosts == fixedCosts)&&(identical(other.fixedCostsUnconfirmed, fixedCostsUnconfirmed) || other.fixedCostsUnconfirmed == fixedCostsUnconfirmed)&&(identical(other.profit, profit) || other.profit == profit)&&(identical(other.recoveredPct, recoveredPct) || other.recoveredPct == recoveredPct)&&(identical(other.waste, waste) || other.waste == waste));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,since,invested,sales,ordersProfit,fixedCosts,fixedCostsUnconfirmed,profit,recoveredPct,waste);

@override
String toString() {
  return 'InvestmentSummary(since: $since, invested: $invested, sales: $sales, ordersProfit: $ordersProfit, fixedCosts: $fixedCosts, fixedCostsUnconfirmed: $fixedCostsUnconfirmed, profit: $profit, recoveredPct: $recoveredPct, waste: $waste)';
}


}

/// @nodoc
abstract mixin class $InvestmentSummaryCopyWith<$Res>  {
  factory $InvestmentSummaryCopyWith(InvestmentSummary value, $Res Function(InvestmentSummary) _then) = _$InvestmentSummaryCopyWithImpl;
@useResult
$Res call({
 DateTime? since, InvestedBreakdown invested, double sales, double ordersProfit, double fixedCosts, int fixedCostsUnconfirmed, double profit, double recoveredPct, InvestmentWaste waste
});


$InvestedBreakdownCopyWith<$Res> get invested;$InvestmentWasteCopyWith<$Res> get waste;

}
/// @nodoc
class _$InvestmentSummaryCopyWithImpl<$Res>
    implements $InvestmentSummaryCopyWith<$Res> {
  _$InvestmentSummaryCopyWithImpl(this._self, this._then);

  final InvestmentSummary _self;
  final $Res Function(InvestmentSummary) _then;

/// Create a copy of InvestmentSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? since = freezed,Object? invested = null,Object? sales = null,Object? ordersProfit = null,Object? fixedCosts = null,Object? fixedCostsUnconfirmed = null,Object? profit = null,Object? recoveredPct = null,Object? waste = null,}) {
  return _then(_self.copyWith(
since: freezed == since ? _self.since : since // ignore: cast_nullable_to_non_nullable
as DateTime?,invested: null == invested ? _self.invested : invested // ignore: cast_nullable_to_non_nullable
as InvestedBreakdown,sales: null == sales ? _self.sales : sales // ignore: cast_nullable_to_non_nullable
as double,ordersProfit: null == ordersProfit ? _self.ordersProfit : ordersProfit // ignore: cast_nullable_to_non_nullable
as double,fixedCosts: null == fixedCosts ? _self.fixedCosts : fixedCosts // ignore: cast_nullable_to_non_nullable
as double,fixedCostsUnconfirmed: null == fixedCostsUnconfirmed ? _self.fixedCostsUnconfirmed : fixedCostsUnconfirmed // ignore: cast_nullable_to_non_nullable
as int,profit: null == profit ? _self.profit : profit // ignore: cast_nullable_to_non_nullable
as double,recoveredPct: null == recoveredPct ? _self.recoveredPct : recoveredPct // ignore: cast_nullable_to_non_nullable
as double,waste: null == waste ? _self.waste : waste // ignore: cast_nullable_to_non_nullable
as InvestmentWaste,
  ));
}
/// Create a copy of InvestmentSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InvestedBreakdownCopyWith<$Res> get invested {
  
  return $InvestedBreakdownCopyWith<$Res>(_self.invested, (value) {
    return _then(_self.copyWith(invested: value));
  });
}/// Create a copy of InvestmentSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InvestmentWasteCopyWith<$Res> get waste {
  
  return $InvestmentWasteCopyWith<$Res>(_self.waste, (value) {
    return _then(_self.copyWith(waste: value));
  });
}
}


/// Adds pattern-matching-related methods to [InvestmentSummary].
extension InvestmentSummaryPatterns on InvestmentSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InvestmentSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InvestmentSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InvestmentSummary value)  $default,){
final _that = this;
switch (_that) {
case _InvestmentSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InvestmentSummary value)?  $default,){
final _that = this;
switch (_that) {
case _InvestmentSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime? since,  InvestedBreakdown invested,  double sales,  double ordersProfit,  double fixedCosts,  int fixedCostsUnconfirmed,  double profit,  double recoveredPct,  InvestmentWaste waste)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InvestmentSummary() when $default != null:
return $default(_that.since,_that.invested,_that.sales,_that.ordersProfit,_that.fixedCosts,_that.fixedCostsUnconfirmed,_that.profit,_that.recoveredPct,_that.waste);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime? since,  InvestedBreakdown invested,  double sales,  double ordersProfit,  double fixedCosts,  int fixedCostsUnconfirmed,  double profit,  double recoveredPct,  InvestmentWaste waste)  $default,) {final _that = this;
switch (_that) {
case _InvestmentSummary():
return $default(_that.since,_that.invested,_that.sales,_that.ordersProfit,_that.fixedCosts,_that.fixedCostsUnconfirmed,_that.profit,_that.recoveredPct,_that.waste);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime? since,  InvestedBreakdown invested,  double sales,  double ordersProfit,  double fixedCosts,  int fixedCostsUnconfirmed,  double profit,  double recoveredPct,  InvestmentWaste waste)?  $default,) {final _that = this;
switch (_that) {
case _InvestmentSummary() when $default != null:
return $default(_that.since,_that.invested,_that.sales,_that.ordersProfit,_that.fixedCosts,_that.fixedCostsUnconfirmed,_that.profit,_that.recoveredPct,_that.waste);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _InvestmentSummary implements InvestmentSummary {
  const _InvestmentSummary({this.since, required this.invested, required this.sales, required this.ordersProfit, required this.fixedCosts, this.fixedCostsUnconfirmed = 0, required this.profit, required this.recoveredPct, required this.waste});
  factory _InvestmentSummary.fromJson(Map<String, dynamic> json) => _$InvestmentSummaryFromJson(json);

@override final  DateTime? since;
// desde quando se conta (a compra mais antiga)
@override final  InvestedBreakdown invested;
@override final  double sales;
@override final  double ordersProfit;
@override final  double fixedCosts;
// custos fixos com as datas por confirmar: o lucro pode estar alto enquanto houver algum
@override@JsonKey() final  int fixedCostsUnconfirmed;
@override final  double profit;
// lucro das encomendas − custos fixos
@override final  double recoveredPct;
// lucro / investido, em %
@override final  InvestmentWaste waste;

/// Create a copy of InvestmentSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InvestmentSummaryCopyWith<_InvestmentSummary> get copyWith => __$InvestmentSummaryCopyWithImpl<_InvestmentSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InvestmentSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InvestmentSummary&&(identical(other.since, since) || other.since == since)&&(identical(other.invested, invested) || other.invested == invested)&&(identical(other.sales, sales) || other.sales == sales)&&(identical(other.ordersProfit, ordersProfit) || other.ordersProfit == ordersProfit)&&(identical(other.fixedCosts, fixedCosts) || other.fixedCosts == fixedCosts)&&(identical(other.fixedCostsUnconfirmed, fixedCostsUnconfirmed) || other.fixedCostsUnconfirmed == fixedCostsUnconfirmed)&&(identical(other.profit, profit) || other.profit == profit)&&(identical(other.recoveredPct, recoveredPct) || other.recoveredPct == recoveredPct)&&(identical(other.waste, waste) || other.waste == waste));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,since,invested,sales,ordersProfit,fixedCosts,fixedCostsUnconfirmed,profit,recoveredPct,waste);

@override
String toString() {
  return 'InvestmentSummary(since: $since, invested: $invested, sales: $sales, ordersProfit: $ordersProfit, fixedCosts: $fixedCosts, fixedCostsUnconfirmed: $fixedCostsUnconfirmed, profit: $profit, recoveredPct: $recoveredPct, waste: $waste)';
}


}

/// @nodoc
abstract mixin class _$InvestmentSummaryCopyWith<$Res> implements $InvestmentSummaryCopyWith<$Res> {
  factory _$InvestmentSummaryCopyWith(_InvestmentSummary value, $Res Function(_InvestmentSummary) _then) = __$InvestmentSummaryCopyWithImpl;
@override @useResult
$Res call({
 DateTime? since, InvestedBreakdown invested, double sales, double ordersProfit, double fixedCosts, int fixedCostsUnconfirmed, double profit, double recoveredPct, InvestmentWaste waste
});


@override $InvestedBreakdownCopyWith<$Res> get invested;@override $InvestmentWasteCopyWith<$Res> get waste;

}
/// @nodoc
class __$InvestmentSummaryCopyWithImpl<$Res>
    implements _$InvestmentSummaryCopyWith<$Res> {
  __$InvestmentSummaryCopyWithImpl(this._self, this._then);

  final _InvestmentSummary _self;
  final $Res Function(_InvestmentSummary) _then;

/// Create a copy of InvestmentSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? since = freezed,Object? invested = null,Object? sales = null,Object? ordersProfit = null,Object? fixedCosts = null,Object? fixedCostsUnconfirmed = null,Object? profit = null,Object? recoveredPct = null,Object? waste = null,}) {
  return _then(_InvestmentSummary(
since: freezed == since ? _self.since : since // ignore: cast_nullable_to_non_nullable
as DateTime?,invested: null == invested ? _self.invested : invested // ignore: cast_nullable_to_non_nullable
as InvestedBreakdown,sales: null == sales ? _self.sales : sales // ignore: cast_nullable_to_non_nullable
as double,ordersProfit: null == ordersProfit ? _self.ordersProfit : ordersProfit // ignore: cast_nullable_to_non_nullable
as double,fixedCosts: null == fixedCosts ? _self.fixedCosts : fixedCosts // ignore: cast_nullable_to_non_nullable
as double,fixedCostsUnconfirmed: null == fixedCostsUnconfirmed ? _self.fixedCostsUnconfirmed : fixedCostsUnconfirmed // ignore: cast_nullable_to_non_nullable
as int,profit: null == profit ? _self.profit : profit // ignore: cast_nullable_to_non_nullable
as double,recoveredPct: null == recoveredPct ? _self.recoveredPct : recoveredPct // ignore: cast_nullable_to_non_nullable
as double,waste: null == waste ? _self.waste : waste // ignore: cast_nullable_to_non_nullable
as InvestmentWaste,
  ));
}

/// Create a copy of InvestmentSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InvestedBreakdownCopyWith<$Res> get invested {
  
  return $InvestedBreakdownCopyWith<$Res>(_self.invested, (value) {
    return _then(_self.copyWith(invested: value));
  });
}/// Create a copy of InvestmentSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InvestmentWasteCopyWith<$Res> get waste {
  
  return $InvestmentWasteCopyWith<$Res>(_self.waste, (value) {
    return _then(_self.copyWith(waste: value));
  });
}
}

// dart format on
