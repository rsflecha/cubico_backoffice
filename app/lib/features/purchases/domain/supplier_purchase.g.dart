// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'supplier_purchase.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SupplierPurchaseLine _$SupplierPurchaseLineFromJson(
  Map<String, dynamic> json,
) => _SupplierPurchaseLine(
  id: (json['id'] as num?)?.toInt(),
  kind: $enumDecode(_$PurchaseLineKindEnumMap, json['kind']),
  filamentId: (json['filament_id'] as num?)?.toInt(),
  componentId: (json['component_id'] as num?)?.toInt(),
  description: json['description'] as String?,
  quantity: (json['quantity'] as num).toInt(),
  unitPrice: (json['unit_price'] as num).toDouble(),
  shippingShare: (json['shipping_share'] as num?)?.toDouble() ?? 0,
);

Map<String, dynamic> _$SupplierPurchaseLineToJson(
  _SupplierPurchaseLine instance,
) => <String, dynamic>{
  'id': instance.id,
  'kind': _$PurchaseLineKindEnumMap[instance.kind]!,
  'filament_id': instance.filamentId,
  'component_id': instance.componentId,
  'description': instance.description,
  'quantity': instance.quantity,
  'unit_price': instance.unitPrice,
  'shipping_share': instance.shippingShare,
};

const _$PurchaseLineKindEnumMap = {
  PurchaseLineKind.filament: 'filament',
  PurchaseLineKind.component: 'component',
  PurchaseLineKind.other: 'other',
};

_SupplierPurchase _$SupplierPurchaseFromJson(Map<String, dynamic> json) =>
    _SupplierPurchase(
      id: (json['id'] as num).toInt(),
      supplier: json['supplier'] as String,
      purchaseDate: dateOnlyFromJson(json['purchase_date'] as String),
      shippingCost: (json['shipping_cost'] as num).toDouble(),
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
      note: json['note'] as String?,
      total: (json['total'] as num).toDouble(),
      lines: (json['lines'] as List<dynamic>)
          .map((e) => SupplierPurchaseLine.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$SupplierPurchaseToJson(_SupplierPurchase instance) =>
    <String, dynamic>{
      'id': instance.id,
      'supplier': instance.supplier,
      'purchase_date': dateOnlyToJson(instance.purchaseDate),
      'shipping_cost': instance.shippingCost,
      'discount': instance.discount,
      'note': instance.note,
      'total': instance.total,
      'lines': instance.lines.map((e) => e.toJson()).toList(),
    };
