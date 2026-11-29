// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'investment_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_InvestedBreakdown _$InvestedBreakdownFromJson(Map<String, dynamic> json) =>
    _InvestedBreakdown(
      total: (json['total'] as num).toDouble(),
      filament: (json['filament'] as num).toDouble(),
      component: (json['component'] as num).toDouble(),
      other: (json['other'] as num).toDouble(),
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
    );

Map<String, dynamic> _$InvestedBreakdownToJson(_InvestedBreakdown instance) =>
    <String, dynamic>{
      'total': instance.total,
      'filament': instance.filament,
      'component': instance.component,
      'other': instance.other,
      'discount': instance.discount,
    };

_InvestmentWaste _$InvestmentWasteFromJson(Map<String, dynamic> json) =>
    _InvestmentWaste(
      boughtG: (json['bought_g'] as num).toDouble(),
      stockG: (json['stock_g'] as num).toDouble(),
      soldG: (json['sold_g'] as num).toDouble(),
      grams: (json['grams'] as num?)?.toDouble(),
      euros: (json['euros'] as num?)?.toDouble(),
      reason: json['reason'] as String?,
      filamentsMissingAdjustment:
          (json['filaments_missing_adjustment'] as num?)?.toInt() ?? 0,
      filamentsSoldWithoutPurchase:
          (json['filaments_sold_without_purchase'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$InvestmentWasteToJson(_InvestmentWaste instance) =>
    <String, dynamic>{
      'bought_g': instance.boughtG,
      'stock_g': instance.stockG,
      'sold_g': instance.soldG,
      'grams': instance.grams,
      'euros': instance.euros,
      'reason': instance.reason,
      'filaments_missing_adjustment': instance.filamentsMissingAdjustment,
      'filaments_sold_without_purchase': instance.filamentsSoldWithoutPurchase,
    };

_InvestmentSummary _$InvestmentSummaryFromJson(Map<String, dynamic> json) =>
    _InvestmentSummary(
      since: json['since'] == null
          ? null
          : DateTime.parse(json['since'] as String),
      invested: InvestedBreakdown.fromJson(
        json['invested'] as Map<String, dynamic>,
      ),
      sales: (json['sales'] as num).toDouble(),
      ordersProfit: (json['orders_profit'] as num).toDouble(),
      fixedCosts: (json['fixed_costs'] as num).toDouble(),
      fixedCostsUnconfirmed:
          (json['fixed_costs_unconfirmed'] as num?)?.toInt() ?? 0,
      profit: (json['profit'] as num).toDouble(),
      recoveredPct: (json['recovered_pct'] as num).toDouble(),
      waste: InvestmentWaste.fromJson(json['waste'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$InvestmentSummaryToJson(_InvestmentSummary instance) =>
    <String, dynamic>{
      'since': instance.since?.toIso8601String(),
      'invested': instance.invested.toJson(),
      'sales': instance.sales,
      'orders_profit': instance.ordersProfit,
      'fixed_costs': instance.fixedCosts,
      'fixed_costs_unconfirmed': instance.fixedCostsUnconfirmed,
      'profit': instance.profit,
      'recovered_pct': instance.recoveredPct,
      'waste': instance.waste.toJson(),
    };
