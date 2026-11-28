/// Datas "só dia" da API ("AAAA-MM-DD") para o JSON dos modelos Freezed.
/// Uso: `@JsonKey(fromJson: dateOnlyFromJson, toJson: dateOnlyToJson)`.
DateTime dateOnlyFromJson(String value) {
  // aceita também "AAAA-MM-DD HH:MM:SS": só interessa o dia
  final d = DateTime.parse(value.substring(0, 10));
  return DateTime(d.year, d.month, d.day);
}

String dateOnlyToJson(DateTime value) {
  final m = value.month.toString().padLeft(2, "0");
  final d = value.day.toString().padLeft(2, "0");
  return "${value.year.toString().padLeft(4, "0")}-$m-$d";
}

DateTime? dateOnlyFromJsonOrNull(String? value) => value == null ? null : dateOnlyFromJson(value);

String? dateOnlyToJsonOrNull(DateTime? value) => value == null ? null : dateOnlyToJson(value);
