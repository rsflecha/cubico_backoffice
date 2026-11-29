import 'package:cubico_backoffice/features/dashboard/domain/month_summary.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:flutter_test/flutter_test.dart';

/// As contas do Dashboard: o mês até hoje, o mês anterior até ao mesmo dia,
/// os dias do gráfico e quantos cartões cabem por linha.

Order _order(int n, DateTime created, double price, {OrderStatus status = OrderStatus.delivered}) => Order(
  id: n,
  orderNumber: n,
  channelId: 1,
  customerName: "Cliente $n",
  status: status,
  createdAt: created,
  updatedAt: created,
  lines: [OrderLine(id: n, variantId: 1, unitPrice: price, unitCost: 2)],
);

void main() {
  group("comparação de meses", () {
    test("as canceladas não contam como encomendas do mês", () {
      final now = DateTime(2026, 11, 29, 10);
      final c = monthComparison([
        _order(1, DateTime(2026, 11, 3), 10),
        _order(2, DateTime(2026, 11, 5), 20, status: OrderStatus.cancelled),
      ], now);
      expect(c.current.orders, 1);
      expect(c.current.sales, 10);
    });

    test("o mês anterior só conta até ao mesmo dia", () {
      final now = DateTime(2026, 11, 10, 9);
      final c = monthComparison([
        _order(1, DateTime(2026, 10, 2), 10),
        _order(2, DateTime(2026, 10, 10, 23, 30), 5), // dia 10: conta
        _order(3, DateTime(2026, 10, 11), 100), // dia 11: já não conta
        _order(4, DateTime(2026, 11, 1), 7),
      ], now);
      expect(c.previous.orders, 2);
      expect(c.previous.sales, 15);
      expect(c.previousLastDay, 10);
      expect(c.current.sales, 7);
    });

    test("31 de março compara com fevereiro inteiro (28 dias)", () {
      final now = DateTime(2026, 3, 31, 12);
      final c = monthComparison([
        _order(1, DateTime(2026, 2, 28, 20), 9),
        _order(2, DateTime(2026, 3, 1), 4),
      ], now);
      expect(c.previous.sales, 9);
      expect(c.previousLastDay, 28);
    });

    test("em janeiro, o mês anterior é dezembro do ano passado", () {
      final now = DateTime(2027, 1, 15);
      final c = monthComparison([_order(1, DateTime(2026, 12, 15), 12)], now);
      expect(c.previous.sales, 12);
    });
  });

  group("dias do gráfico", () {
    final now = DateTime(2026, 11, 29, 10);

    test("hoje sem encomendas não aparece como 0: o gráfico acaba ontem", () {
      final days = chartDays([_order(1, DateTime(2026, 11, 28), 10)], now);
      expect(days.length, 13);
      expect(days.first.day, DateTime(2026, 11, 16));
      expect(days.last.day, DateTime(2026, 11, 28));
      expect(days.last.sales, 10);
    });

    test("hoje com uma venda aparece", () {
      final days = chartDays([_order(1, DateTime(2026, 11, 29, 9), 10)], now);
      expect(days.length, 14);
      expect(days.last.day, DateTime(2026, 11, 29));
      expect(days.last.sales, 10);
    });

    test("uma cancelada hoje não faz aparecer o dia de hoje", () {
      final days = chartDays([_order(1, DateTime(2026, 11, 29, 9), 10, status: OrderStatus.cancelled)], now);
      expect(days.length, 13);
    });
  });

  group("períodos do gráfico", () {
    final now = DateTime(2026, 11, 29, 10);

    test("7 e 30 dias: começam no dia certo", () {
      final week = chartDays([_order(1, DateTime(2026, 11, 29, 8), 5)], now, days: 7);
      expect(week.length, 7);
      expect(week.first.day, DateTime(2026, 11, 23));
      final month = chartDays([], now, days: 30);
      expect(month.length, 29); // hoje sem encomendas fica de fora
      expect(month.first.day, DateTime(2026, 10, 31));
    });

    test("totais do período e do período anterior, sem as canceladas", () {
      final t = periodTotals([
        _order(1, DateTime(2026, 11, 29, 8), 10), // hoje: conta
        _order(2, DateTime(2026, 11, 23), 5), // 1.º dia dos 7: conta
        _order(3, DateTime(2026, 11, 22), 7), // período anterior
        _order(4, DateTime(2026, 11, 16), 3), // 1.º dia do anterior
        _order(5, DateTime(2026, 11, 15), 100), // fora dos dois
        _order(6, DateTime(2026, 11, 24), 50, status: OrderStatus.cancelled),
      ], now, days: 7);
      expect(t.current.sales, 15);
      expect(t.current.orders, 2);
      expect(t.previous.sales, 10);
    });
  });

  group("escala do gráfico", () {
    test("números redondos, cerca de 4 linhas", () {
      expect(niceStep(40), 10);
      expect(niceStep(175), 50);
      expect(niceStep(1234), 500);
    });

    test("nunca menos de 1 € nem 0", () {
      expect(niceStep(0), 10);
      expect(niceStep(3), 1);
    });
  });

  group("cartões por linha", () {
    test("no telemóvel, 2 por linha", () {
      expect(kpiColumns(7, 360, isPhone: true), 2);
    });

    test("no ecrã grande, os 7 cartões ficam em 2 linhas equilibradas (4 + 3)", () {
      expect(kpiColumns(7, 1400), 4);
    });

    test("num ecrã médio, os que couberem com pelo menos 200 px", () {
      expect(kpiColumns(7, 650), 3);
    });

    test("o colaborador tem só 2 cartões: ficam lado a lado", () {
      expect(kpiColumns(2, 1400), 2);
    });
  });
}
