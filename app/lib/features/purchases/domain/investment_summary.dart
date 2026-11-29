import 'package:freezed_annotation/freezed_annotation.dart';

part 'investment_summary.freezed.dart';
part 'investment_summary.g.dart';

/// Quanto se investiu, por tipo de linha.
@freezed
abstract class InvestedBreakdown with _$InvestedBreakdown {
  const factory InvestedBreakdown({
    required double total,
    required double filament,
    required double component,
    required double other,
    // os descontos das compras (migração 017): já tirados ao total, à parte dos tipos
    @Default(0) double discount,
  }) = _InvestedBreakdown;

  factory InvestedBreakdown.fromJson(Map<String, dynamic> json) => _$InvestedBreakdownFromJson(json);
}

/// O desperdício de filamento: comprado − em stock − vendido.
/// `grams`/`euros` vêm vazios quando a conta não é de confiança (ver `reason`).
@freezed
abstract class InvestmentWaste with _$InvestmentWaste {
  const factory InvestmentWaste({
    required double boughtG,
    required double stockG,
    required double soldG,
    double? grams,
    double? euros,
    String? reason, // "missing_adjustments" | "negative" | null
    @Default(0) int filamentsMissingAdjustment,
    @Default(0) int filamentsSoldWithoutPurchase,
  }) = _InvestmentWaste;

  factory InvestmentWaste.fromJson(Map<String, dynamic> json) => _$InvestmentWasteFromJson(json);
}

/// Investimento e retorno (GET /api/investment-summary).
@freezed
abstract class InvestmentSummary with _$InvestmentSummary {
  const factory InvestmentSummary({
    DateTime? since, // desde quando se conta (a compra mais antiga)
    required InvestedBreakdown invested,
    required double sales,
    required double ordersProfit,
    required double fixedCosts,
    // custos fixos com as datas por confirmar: o lucro pode estar alto enquanto houver algum
    @Default(0) int fixedCostsUnconfirmed,
    required double profit, // lucro das encomendas − custos fixos
    required double recoveredPct, // lucro / investido, em %
    required InvestmentWaste waste,
  }) = _InvestmentSummary;

  factory InvestmentSummary.fromJson(Map<String, dynamic> json) => _$InvestmentSummaryFromJson(json);
}
