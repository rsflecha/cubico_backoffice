import 'package:cubico_backoffice/core/json/date_only.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'supplier_purchase.freezed.dart';
part 'supplier_purchase.g.dart';

/// O que se comprou numa linha (nomes iguais aos da API).
enum PurchaseLineKind { filament, component, other }

/// Uma linha de uma compra a um fornecedor.
@freezed
abstract class SupplierPurchaseLine with _$SupplierPurchaseLine {
  const SupplierPurchaseLine._();

  const factory SupplierPurchaseLine({
    int? id,
    required PurchaseLineKind kind,
    int? filamentId, // só nas linhas de filamento
    int? componentId, // só nas linhas de componente
    String? description, // obrigatória nas linhas "outro"
    required int quantity, // rolos, unidades…
    required double unitPrice, // € por rolo/unidade
    @Default(0) double shippingShare, // parte dos portes da compra (calculada pela API)
  }) = _SupplierPurchaseLine;

  factory SupplierPurchaseLine.fromJson(Map<String, dynamic> json) => _$SupplierPurchaseLineFromJson(json);

  /// Quantidade × preço (sem portes).
  double get value => quantity * unitPrice;
}

/// Uma compra a um fornecedor, com as suas linhas.
@freezed
abstract class SupplierPurchase with _$SupplierPurchase {
  const factory SupplierPurchase({
    required int id,
    required String supplier,
    @JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) required DateTime purchaseDate,
    required double shippingCost,
    // desconto do vendedor na compra toda (migração 017): só baixa o total, não mexe nos preços das linhas
    @Default(0) double discount,
    String? note,
    required double total, // linhas + portes − desconto (calculado pela API)
    required List<SupplierPurchaseLine> lines,
  }) = _SupplierPurchase;

  factory SupplierPurchase.fromJson(Map<String, dynamic> json) => _$SupplierPurchaseFromJson(json);
}
