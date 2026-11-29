import 'package:cubico_backoffice/features/dashboard/domain/dashboard_insights.dart';
import 'package:cubico_backoffice/features/dashboard/domain/month_summary.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:flutter_test/flutter_test.dart';

/// As contas novas do Dashboard v2: tendência dos cartões, valor médio, vendas por canal,
/// produtos mais vendidos e atividade recente (só com as encomendas que a app já tem).

final _now = DateTime(2026, 11, 29, 15);

Order _order(
  int n, {
  int channel = 1,
  DateTime? created,
  DateTime? updated,
  OrderStatus status = OrderStatus.delivered,
  List<OrderLine>? lines,
}) {
  final c = created ?? DateTime(2026, 11, 10);
  return Order(
    id: n,
    orderNumber: 1000 + n,
    channelId: channel,
    customerName: "Cliente $n",
    status: status,
    createdAt: c,
    updatedAt: updated ?? c,
    lines: lines ?? [OrderLine(id: n, variantId: 1, unitPrice: 10, unitCost: 2)],
  );
}

OrderLine _line(int variant, int qty, double price, {double discount = 0}) =>
    OrderLine(id: variant * 100 + qty, variantId: variant, quantity: qty, unitPrice: price, unitCost: 1, discount: discount);

void main() {
  group("tendência", () {
    test("percentagem face ao período anterior", () {
      expect(changePct(150, 100), closeTo(50, 0.001));
      expect(changePct(50, 100), closeTo(-50, 0.001));
    });

    test("sem nada no período anterior não há percentagem (nunca +∞ %)", () {
      expect(changePct(80, 0), isNull);
      expect(changePct(0, 0), isNull);
    });

    test("com o anterior negativo a percentagem não diz nada: null", () {
      expect(changePct(10, -20), isNull);
    });
  });

  group("valor médio por encomenda", () {
    test("vendas a dividir pelas encomendas", () {
      expect(averageOrderValue(const PeriodTotals(orders: 4, sales: 100, profit: 30)), 25);
    });

    test("sem encomendas: null (o cartão mostra —)", () {
      expect(averageOrderValue(const PeriodTotals(orders: 0, sales: 0, profit: 0)), isNull);
    });
  });

  group("vendas por canal", () {
    test("só este mês, sem canceladas, do maior para o menor", () {
      final result = salesByChannel([
        _order(1, channel: 1),
        _order(2, channel: 2, lines: [_line(1, 3, 10)]),
        _order(3, channel: 2, status: OrderStatus.cancelled),
        _order(4, channel: 3, created: DateTime(2026, 10, 30)), // mês passado
      ], _now);
      expect(result.map((c) => c.channelId), [2, 1]);
      expect(result.first.sales, 30);
      expect(result.first.orders, 1);
    });

    test("mais de 4 canais: os mais pequenos juntam-se em «Outros» (channelId null)", () {
      final result = salesByChannel([
        for (var ch = 1; ch <= 6; ch++) _order(ch, channel: ch, lines: [_line(1, 1, ch * 10.0)]),
      ], _now);
      expect(result, hasLength(4));
      expect(result.map((c) => c.channelId).take(3), [6, 5, 4]);
      expect(result.last.channelId, isNull);
      expect(result.last.sales, 10 + 20 + 30);
      expect(result.last.orders, 3);
    });

    test("canal sem vendas (só encomendas a 0 €) não entra no donut", () {
      final result = salesByChannel([_order(1, lines: [_line(1, 1, 0)])], _now);
      expect(result, isEmpty);
    });
  });

  group("produtos mais vendidos", () {
    final variantToProduct = {1: 10, 2: 10, 3: 20};

    test("junta as variantes do mesmo produto e ordena pelas unidades", () {
      final result = topProducts([
        _order(1, lines: [_line(1, 2, 12), _line(3, 1, 5)]),
        _order(2, lines: [_line(2, 1, 12, discount: 2)]),
      ], _now, variantToProduct);
      expect(result.map((p) => p.productId), [10, 20]);
      expect(result.first.units, 3);
      expect(result.first.sales, 2 * 12 + 12 - 2);
    });

    test("canceladas e de outros meses não contam; no máximo [limit]", () {
      final result = topProducts([
        _order(1, status: OrderStatus.cancelled, lines: [_line(1, 9, 1)]),
        _order(2, created: DateTime(2026, 10, 1), lines: [_line(1, 9, 1)]),
        _order(3, lines: [_line(3, 1, 5)]),
      ], _now, variantToProduct, limit: 1);
      expect(result, hasLength(1));
      expect(result.single.productId, 20);
    });

    test("variante que já não existe: fica à parte, com productId null", () {
      final result = topProducts([
        _order(1, lines: [_line(99, 1, 5)]),
      ], _now, variantToProduct);
      expect(result.single.productId, isNull);
    });
  });

  group("atividade recente", () {
    test("as mexidas há menos tempo primeiro, no máximo [limit]", () {
      final result = recentActivity([
        _order(1, updated: DateTime(2026, 11, 20)),
        _order(2, updated: DateTime(2026, 11, 28)),
        _order(3, updated: DateTime(2026, 11, 25)),
      ], limit: 2);
      expect(result.map((a) => a.order.id), [2, 3]);
    });

    test("nova se nunca foi mexida depois de criada (até 1 minuto de diferença)", () {
      final created = DateTime(2026, 11, 28, 10);
      final result = recentActivity([
        _order(1, created: created, updated: created.add(const Duration(seconds: 20))),
        _order(2, created: created, updated: created.add(const Duration(hours: 3))),
      ]);
      expect(result.firstWhere((a) => a.order.id == 1).isNew, isTrue);
      expect(result.firstWhere((a) => a.order.id == 2).isNew, isFalse);
    });
  });

  group("há quanto tempo", () {
    test("minutos, horas, ontem, dias, data", () {
      expect(timeAgo(_now.subtract(const Duration(seconds: 30)), _now), "agora");
      expect(timeAgo(_now.subtract(const Duration(minutes: 5)), _now), "há 5 min");
      expect(timeAgo(_now.subtract(const Duration(hours: 2)), _now), "há 2 h");
      expect(timeAgo(DateTime(2026, 11, 28, 23), _now), "ontem");
      expect(timeAgo(DateTime(2026, 11, 25, 9), _now), "há 4 dias");
      expect(timeAgo(DateTime(2026, 11, 1), _now), "01/11");
    });

    test("ontem conta pelo calendário: 23h de ontem às 9h de hoje é «ontem», não «há 10 h»", () {
      expect(timeAgo(DateTime(2026, 11, 28, 23), DateTime(2026, 11, 29, 9)), "ontem");
    });
  });
}
