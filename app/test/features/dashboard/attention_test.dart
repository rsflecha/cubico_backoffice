import 'package:cubico_backoffice/features/dashboard/domain/attention.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Atrasada" e a lista "Precisam de atenção" do Dashboard.

Order _order(int n, OrderStatus status, DateTime? shipBy) => Order(
  id: n,
  orderNumber: n,
  channelId: 1,
  customerName: "Cliente $n",
  status: status,
  shipByDate: shipBy,
  createdAt: DateTime(2026, 11, 1),
  updatedAt: DateTime(2026, 11, 1),
);

void main() {
  // 28/11/2026 às 10h
  final now = DateTime(2026, 11, 28, 10);

  test("no próprio dia do prazo ainda não está atrasada; no dia seguinte, está", () {
    final dueToday = _order(1, OrderStatus.pending, DateTime(2026, 11, 28));
    final dueYesterday = _order(2, OrderStatus.pending, DateTime(2026, 11, 27));
    expect(dueToday.isOverdueAt(now), isFalse);
    expect(dueYesterday.isOverdueAt(now), isTrue);
    // a última hora do dia do prazo continua a tempo
    expect(dueToday.isOverdueAt(DateTime(2026, 11, 28, 23, 59)), isFalse);
    expect(dueToday.isOverdueAt(DateTime(2026, 11, 29, 0, 1)), isTrue);
  });

  test("enviada ou entregue nunca está atrasada", () {
    final shipped = _order(1, OrderStatus.shipped, DateTime(2026, 11, 1));
    expect(shipped.isOverdueAt(now), isFalse);
  });

  test("a lista de atenção inclui uma pronta atrasada e ordena por urgência", () {
    final list = attentionOrders([
      _order(1, OrderStatus.pending, DateTime(2026, 12, 3)),
      _order(2, OrderStatus.ready, DateTime(2026, 11, 26)), // pronta e atrasada: tem de aparecer
      _order(3, OrderStatus.ready, DateTime(2026, 12, 1)), // pronta e a tempo: não
      _order(4, OrderStatus.inProduction, null),
      _order(5, OrderStatus.inProduction, DateTime(2026, 11, 30)),
      _order(6, OrderStatus.shipped, DateTime(2026, 11, 20)), // enviada: não
    ], now);

    expect(list.map((o) => o.orderNumber), [2, 5, 1, 4]);
  });

  test("todas as atrasadas aparecem na lista de atenção", () {
    final orders = [
      _order(1, OrderStatus.pending, DateTime(2026, 11, 20)),
      _order(2, OrderStatus.inProduction, DateTime(2026, 11, 21)),
      _order(3, OrderStatus.ready, DateTime(2026, 11, 22)),
    ];
    final attention = attentionOrders(orders, now);
    for (final o in orders.where((o) => o.isOverdueAt(now))) {
      expect(attention, contains(o));
    }
  });
}
