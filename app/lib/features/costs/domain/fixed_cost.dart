import 'package:cubico_backoffice/core/json/date_only.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'fixed_cost.freezed.dart';
part 'fixed_cost.g.dart';

/// Um custo que se paga todos os meses, venda-se muito ou pouco (Etsy Plus, alojamento…).
@freezed
abstract class FixedCost with _$FixedCost {
  const FixedCost._();

  const factory FixedCost({
    required int id,
    required String name,
    required double monthlyValue, // € por mês
    // primeiro mês em que se paga (dia 1)
    @JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson) required DateTime startMonth,
    // último mês em que se paga (dia 1); null = ainda se paga
    @JsonKey(fromJson: dateOnlyFromJsonOrNull, toJson: dateOnlyToJsonOrNull) DateTime? endMonth,
    // false enquanto o Rui não confirmou as datas
    @Default(false) bool datesConfirmed,
  }) = _FixedCost;

  factory FixedCost.fromJson(Map<String, dynamic> json) => _$FixedCostFromJson(json);

  /// Paga-se neste mês? Início ≤ mês e (sem fim ou fim ≥ mês).
  bool isActiveIn(int year, int month) {
    final key = year * 12 + month;
    if (startMonth.year * 12 + startMonth.month > key) return false;
    final end = endMonth;
    return end == null || end.year * 12 + end.month >= key;
  }
}
