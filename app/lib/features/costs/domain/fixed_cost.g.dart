// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fixed_cost.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_FixedCost _$FixedCostFromJson(Map<String, dynamic> json) => _FixedCost(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String,
  monthlyValue: (json['monthly_value'] as num).toDouble(),
  startMonth: dateOnlyFromJson(json['start_month'] as String),
  endMonth: dateOnlyFromJsonOrNull(json['end_month'] as String?),
  datesConfirmed: json['dates_confirmed'] as bool? ?? false,
);

Map<String, dynamic> _$FixedCostToJson(_FixedCost instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'monthly_value': instance.monthlyValue,
      'start_month': dateOnlyToJson(instance.startMonth),
      'end_month': dateOnlyToJsonOrNull(instance.endMonth),
      'dates_confirmed': instance.datesConfirmed,
    };
