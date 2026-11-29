// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'supplier_purchase.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SupplierPurchaseLine {

 int? get id; PurchaseLineKind get kind; int? get filamentId;// só nas linhas de filamento
 int? get componentId;// só nas linhas de componente
 String? get description;// obrigatória nas linhas "outro"
 int get quantity;// rolos, unidades…
 double get unitPrice;// € por rolo/unidade
 double get shippingShare;
/// Create a copy of SupplierPurchaseLine
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SupplierPurchaseLineCopyWith<SupplierPurchaseLine> get copyWith => _$SupplierPurchaseLineCopyWithImpl<SupplierPurchaseLine>(this as SupplierPurchaseLine, _$identity);

  /// Serializes this SupplierPurchaseLine to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SupplierPurchaseLine&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.filamentId, filamentId) || other.filamentId == filamentId)&&(identical(other.componentId, componentId) || other.componentId == componentId)&&(identical(other.description, description) || other.description == description)&&(identical(other.quantity, quantity) || other.quantity == quantity)&&(identical(other.unitPrice, unitPrice) || other.unitPrice == unitPrice)&&(identical(other.shippingShare, shippingShare) || other.shippingShare == shippingShare));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,kind,filamentId,componentId,description,quantity,unitPrice,shippingShare);

@override
String toString() {
  return 'SupplierPurchaseLine(id: $id, kind: $kind, filamentId: $filamentId, componentId: $componentId, description: $description, quantity: $quantity, unitPrice: $unitPrice, shippingShare: $shippingShare)';
}


}

/// @nodoc
abstract mixin class $SupplierPurchaseLineCopyWith<$Res>  {
  factory $SupplierPurchaseLineCopyWith(SupplierPurchaseLine value, $Res Function(SupplierPurchaseLine) _then) = _$SupplierPurchaseLineCopyWithImpl;
@useResult
$Res call({
 int? id, PurchaseLineKind kind, int? filamentId, int? componentId, String? description, int quantity, double unitPrice, double shippingShare
});




}
/// @nodoc
class _$SupplierPurchaseLineCopyWithImpl<$Res>
    implements $SupplierPurchaseLineCopyWith<$Res> {
  _$SupplierPurchaseLineCopyWithImpl(this._self, this._then);

  final SupplierPurchaseLine _self;
  final $Res Function(SupplierPurchaseLine) _then;

/// Create a copy of SupplierPurchaseLine
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? kind = null,Object? filamentId = freezed,Object? componentId = freezed,Object? description = freezed,Object? quantity = null,Object? unitPrice = null,Object? shippingShare = null,}) {
  return _then(_self.copyWith(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as PurchaseLineKind,filamentId: freezed == filamentId ? _self.filamentId : filamentId // ignore: cast_nullable_to_non_nullable
as int?,componentId: freezed == componentId ? _self.componentId : componentId // ignore: cast_nullable_to_non_nullable
as int?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,quantity: null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int,unitPrice: null == unitPrice ? _self.unitPrice : unitPrice // ignore: cast_nullable_to_non_nullable
as double,shippingShare: null == shippingShare ? _self.shippingShare : shippingShare // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [SupplierPurchaseLine].
extension SupplierPurchaseLinePatterns on SupplierPurchaseLine {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SupplierPurchaseLine value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SupplierPurchaseLine() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SupplierPurchaseLine value)  $default,){
final _that = this;
switch (_that) {
case _SupplierPurchaseLine():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SupplierPurchaseLine value)?  $default,){
final _that = this;
switch (_that) {
case _SupplierPurchaseLine() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  PurchaseLineKind kind,  int? filamentId,  int? componentId,  String? description,  int quantity,  double unitPrice,  double shippingShare)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SupplierPurchaseLine() when $default != null:
return $default(_that.id,_that.kind,_that.filamentId,_that.componentId,_that.description,_that.quantity,_that.unitPrice,_that.shippingShare);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  PurchaseLineKind kind,  int? filamentId,  int? componentId,  String? description,  int quantity,  double unitPrice,  double shippingShare)  $default,) {final _that = this;
switch (_that) {
case _SupplierPurchaseLine():
return $default(_that.id,_that.kind,_that.filamentId,_that.componentId,_that.description,_that.quantity,_that.unitPrice,_that.shippingShare);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  PurchaseLineKind kind,  int? filamentId,  int? componentId,  String? description,  int quantity,  double unitPrice,  double shippingShare)?  $default,) {final _that = this;
switch (_that) {
case _SupplierPurchaseLine() when $default != null:
return $default(_that.id,_that.kind,_that.filamentId,_that.componentId,_that.description,_that.quantity,_that.unitPrice,_that.shippingShare);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SupplierPurchaseLine extends SupplierPurchaseLine {
  const _SupplierPurchaseLine({this.id, required this.kind, this.filamentId, this.componentId, this.description, required this.quantity, required this.unitPrice, this.shippingShare = 0}): super._();
  factory _SupplierPurchaseLine.fromJson(Map<String, dynamic> json) => _$SupplierPurchaseLineFromJson(json);

@override final  int? id;
@override final  PurchaseLineKind kind;
@override final  int? filamentId;
// só nas linhas de filamento
@override final  int? componentId;
// só nas linhas de componente
@override final  String? description;
// obrigatória nas linhas "outro"
@override final  int quantity;
// rolos, unidades…
@override final  double unitPrice;
// € por rolo/unidade
@override@JsonKey() final  double shippingShare;

/// Create a copy of SupplierPurchaseLine
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SupplierPurchaseLineCopyWith<_SupplierPurchaseLine> get copyWith => __$SupplierPurchaseLineCopyWithImpl<_SupplierPurchaseLine>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SupplierPurchaseLineToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SupplierPurchaseLine&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.filamentId, filamentId) || other.filamentId == filamentId)&&(identical(other.componentId, componentId) || other.componentId == componentId)&&(identical(other.description, description) || other.description == description)&&(identical(other.quantity, quantity) || other.quantity == quantity)&&(identical(other.unitPrice, unitPrice) || other.unitPrice == unitPrice)&&(identical(other.shippingShare, shippingShare) || other.shippingShare == shippingShare));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,kind,filamentId,componentId,description,quantity,unitPrice,shippingShare);

@override
String toString() {
  return 'SupplierPurchaseLine(id: $id, kind: $kind, filamentId: $filamentId, componentId: $componentId, description: $description, quantity: $quantity, unitPrice: $unitPrice, shippingShare: $shippingShare)';
}


}

/// @nodoc
abstract mixin class _$SupplierPurchaseLineCopyWith<$Res> implements $SupplierPurchaseLineCopyWith<$Res> {
  factory _$SupplierPurchaseLineCopyWith(_SupplierPurchaseLine value, $Res Function(_SupplierPurchaseLine) _then) = __$SupplierPurchaseLineCopyWithImpl;
@override @useResult
$Res call({
 int? id, PurchaseLineKind kind, int? filamentId, int? componentId, String? description, int quantity, double unitPrice, double shippingShare
});




}
/// @nodoc
class __$SupplierPurchaseLineCopyWithImpl<$Res>
    implements _$SupplierPurchaseLineCopyWith<$Res> {
  __$SupplierPurchaseLineCopyWithImpl(this._self, this._then);

  final _SupplierPurchaseLine _self;
  final $Res Function(_SupplierPurchaseLine) _then;

/// Create a copy of SupplierPurchaseLine
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? kind = null,Object? filamentId = freezed,Object? componentId = freezed,Object? description = freezed,Object? quantity = null,Object? unitPrice = null,Object? shippingShare = null,}) {
  return _then(_SupplierPurchaseLine(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as PurchaseLineKind,filamentId: freezed == filamentId ? _self.filamentId : filamentId // ignore: cast_nullable_to_non_nullable
as int?,componentId: freezed == componentId ? _self.componentId : componentId // ignore: cast_nullable_to_non_nullable
as int?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,quantity: null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int,unitPrice: null == unitPrice ? _self.unitPrice : unitPrice // ignore: cast_nullable_to_non_nullable
as double,shippingShare: null == shippingShare ? _self.shippingShare : shippingShare // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$SupplierPurchase {

 int get id; String get supplier;@JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) DateTime get purchaseDate; double get shippingCost;// desconto do vendedor na compra toda (migração 017): só baixa o total, não mexe nos preços das linhas
 double get discount; String? get note; double get total;// linhas + portes − desconto (calculado pela API)
 List<SupplierPurchaseLine> get lines;
/// Create a copy of SupplierPurchase
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SupplierPurchaseCopyWith<SupplierPurchase> get copyWith => _$SupplierPurchaseCopyWithImpl<SupplierPurchase>(this as SupplierPurchase, _$identity);

  /// Serializes this SupplierPurchase to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SupplierPurchase&&(identical(other.id, id) || other.id == id)&&(identical(other.supplier, supplier) || other.supplier == supplier)&&(identical(other.purchaseDate, purchaseDate) || other.purchaseDate == purchaseDate)&&(identical(other.shippingCost, shippingCost) || other.shippingCost == shippingCost)&&(identical(other.discount, discount) || other.discount == discount)&&(identical(other.note, note) || other.note == note)&&(identical(other.total, total) || other.total == total)&&const DeepCollectionEquality().equals(other.lines, lines));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,supplier,purchaseDate,shippingCost,discount,note,total,const DeepCollectionEquality().hash(lines));

@override
String toString() {
  return 'SupplierPurchase(id: $id, supplier: $supplier, purchaseDate: $purchaseDate, shippingCost: $shippingCost, discount: $discount, note: $note, total: $total, lines: $lines)';
}


}

/// @nodoc
abstract mixin class $SupplierPurchaseCopyWith<$Res>  {
  factory $SupplierPurchaseCopyWith(SupplierPurchase value, $Res Function(SupplierPurchase) _then) = _$SupplierPurchaseCopyWithImpl;
@useResult
$Res call({
 int id, String supplier,@JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) DateTime purchaseDate, double shippingCost, double discount, String? note, double total, List<SupplierPurchaseLine> lines
});




}
/// @nodoc
class _$SupplierPurchaseCopyWithImpl<$Res>
    implements $SupplierPurchaseCopyWith<$Res> {
  _$SupplierPurchaseCopyWithImpl(this._self, this._then);

  final SupplierPurchase _self;
  final $Res Function(SupplierPurchase) _then;

/// Create a copy of SupplierPurchase
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? supplier = null,Object? purchaseDate = null,Object? shippingCost = null,Object? discount = null,Object? note = freezed,Object? total = null,Object? lines = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,supplier: null == supplier ? _self.supplier : supplier // ignore: cast_nullable_to_non_nullable
as String,purchaseDate: null == purchaseDate ? _self.purchaseDate : purchaseDate // ignore: cast_nullable_to_non_nullable
as DateTime,shippingCost: null == shippingCost ? _self.shippingCost : shippingCost // ignore: cast_nullable_to_non_nullable
as double,discount: null == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as double,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as double,lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<SupplierPurchaseLine>,
  ));
}

}


/// Adds pattern-matching-related methods to [SupplierPurchase].
extension SupplierPurchasePatterns on SupplierPurchase {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SupplierPurchase value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SupplierPurchase() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SupplierPurchase value)  $default,){
final _that = this;
switch (_that) {
case _SupplierPurchase():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SupplierPurchase value)?  $default,){
final _that = this;
switch (_that) {
case _SupplierPurchase() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String supplier, @JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson)  DateTime purchaseDate,  double shippingCost,  double discount,  String? note,  double total,  List<SupplierPurchaseLine> lines)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SupplierPurchase() when $default != null:
return $default(_that.id,_that.supplier,_that.purchaseDate,_that.shippingCost,_that.discount,_that.note,_that.total,_that.lines);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String supplier, @JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson)  DateTime purchaseDate,  double shippingCost,  double discount,  String? note,  double total,  List<SupplierPurchaseLine> lines)  $default,) {final _that = this;
switch (_that) {
case _SupplierPurchase():
return $default(_that.id,_that.supplier,_that.purchaseDate,_that.shippingCost,_that.discount,_that.note,_that.total,_that.lines);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String supplier, @JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson)  DateTime purchaseDate,  double shippingCost,  double discount,  String? note,  double total,  List<SupplierPurchaseLine> lines)?  $default,) {final _that = this;
switch (_that) {
case _SupplierPurchase() when $default != null:
return $default(_that.id,_that.supplier,_that.purchaseDate,_that.shippingCost,_that.discount,_that.note,_that.total,_that.lines);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SupplierPurchase implements SupplierPurchase {
  const _SupplierPurchase({required this.id, required this.supplier, @JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) required this.purchaseDate, required this.shippingCost, this.discount = 0, this.note, required this.total, required final  List<SupplierPurchaseLine> lines}): _lines = lines;
  factory _SupplierPurchase.fromJson(Map<String, dynamic> json) => _$SupplierPurchaseFromJson(json);

@override final  int id;
@override final  String supplier;
@override@JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) final  DateTime purchaseDate;
@override final  double shippingCost;
// desconto do vendedor na compra toda (migração 017): só baixa o total, não mexe nos preços das linhas
@override@JsonKey() final  double discount;
@override final  String? note;
@override final  double total;
// linhas + portes − desconto (calculado pela API)
 final  List<SupplierPurchaseLine> _lines;
// linhas + portes − desconto (calculado pela API)
@override List<SupplierPurchaseLine> get lines {
  if (_lines is EqualUnmodifiableListView) return _lines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lines);
}


/// Create a copy of SupplierPurchase
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SupplierPurchaseCopyWith<_SupplierPurchase> get copyWith => __$SupplierPurchaseCopyWithImpl<_SupplierPurchase>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SupplierPurchaseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SupplierPurchase&&(identical(other.id, id) || other.id == id)&&(identical(other.supplier, supplier) || other.supplier == supplier)&&(identical(other.purchaseDate, purchaseDate) || other.purchaseDate == purchaseDate)&&(identical(other.shippingCost, shippingCost) || other.shippingCost == shippingCost)&&(identical(other.discount, discount) || other.discount == discount)&&(identical(other.note, note) || other.note == note)&&(identical(other.total, total) || other.total == total)&&const DeepCollectionEquality().equals(other._lines, _lines));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,supplier,purchaseDate,shippingCost,discount,note,total,const DeepCollectionEquality().hash(_lines));

@override
String toString() {
  return 'SupplierPurchase(id: $id, supplier: $supplier, purchaseDate: $purchaseDate, shippingCost: $shippingCost, discount: $discount, note: $note, total: $total, lines: $lines)';
}


}

/// @nodoc
abstract mixin class _$SupplierPurchaseCopyWith<$Res> implements $SupplierPurchaseCopyWith<$Res> {
  factory _$SupplierPurchaseCopyWith(_SupplierPurchase value, $Res Function(_SupplierPurchase) _then) = __$SupplierPurchaseCopyWithImpl;
@override @useResult
$Res call({
 int id, String supplier,@JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) DateTime purchaseDate, double shippingCost, double discount, String? note, double total, List<SupplierPurchaseLine> lines
});




}
/// @nodoc
class __$SupplierPurchaseCopyWithImpl<$Res>
    implements _$SupplierPurchaseCopyWith<$Res> {
  __$SupplierPurchaseCopyWithImpl(this._self, this._then);

  final _SupplierPurchase _self;
  final $Res Function(_SupplierPurchase) _then;

/// Create a copy of SupplierPurchase
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? supplier = null,Object? purchaseDate = null,Object? shippingCost = null,Object? discount = null,Object? note = freezed,Object? total = null,Object? lines = null,}) {
  return _then(_SupplierPurchase(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,supplier: null == supplier ? _self.supplier : supplier // ignore: cast_nullable_to_non_nullable
as String,purchaseDate: null == purchaseDate ? _self.purchaseDate : purchaseDate // ignore: cast_nullable_to_non_nullable
as DateTime,shippingCost: null == shippingCost ? _self.shippingCost : shippingCost // ignore: cast_nullable_to_non_nullable
as double,discount: null == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as double,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as double,lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<SupplierPurchaseLine>,
  ));
}


}

// dart format on
