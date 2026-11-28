import 'package:cubico_backoffice/features/costs/domain/fixed_cost.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("sem fim: ativo a partir do mês de início", () {
    final c = FixedCost(id: 1, name: "Etsy Plus", monthlyValue: 8.92, startMonth: DateTime(2026, 3));
    expect(c.datesConfirmed, isFalse);
    expect(c.isActiveIn(2026, 2), isFalse);
    expect(c.isActiveIn(2026, 3), isTrue);
    expect(c.isActiveIn(2027, 1), isTrue);
  });

  test("com fim: o mês do fim ainda conta, o seguinte não", () {
    final c = FixedCost(
      id: 1,
      name: "Etsy Plus",
      monthlyValue: 8.92,
      startMonth: DateTime(2026, 3),
      endMonth: DateTime(2026, 5),
    );
    expect(c.isActiveIn(2026, 5), isTrue);
    expect(c.isActiveIn(2026, 6), isFalse);
  });

  test("JSON: start_month e end_month como AAAA-MM-01", () {
    final c = FixedCost.fromJson({
      "id": 1,
      "name": "Claude Pro",
      "monthly_value": 18,
      "start_month": "2026-01-01",
      "end_month": null,
      "dates_confirmed": true,
    });
    expect(c.startMonth, DateTime(2026, 1));
    expect(c.endMonth, isNull);
    expect(c.datesConfirmed, isTrue);
    final out = c.copyWith(endMonth: DateTime(2026, 4)).toJson();
    expect(out["start_month"], "2026-01-01");
    expect(out["end_month"], "2026-04-01");
  });
}
