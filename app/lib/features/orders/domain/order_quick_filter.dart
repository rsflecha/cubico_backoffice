import 'package:cubico_backoffice/features/orders/domain/order.dart';

/// Os filtros que os KPIs do Dashboard abrem nas Encomendas. Cada um usa a MESMA regra
/// do número do cartão, para a lista ter tantas encomendas como o KPI diz.
enum OrderQuickFilter {
  /// Vendas, lucro, encomendas e valor médio do mês: as criadas este mês, sem as
  /// canceladas (como `monthComparison` em dashboard/domain/month_summary.dart).
  thisMonth("Este mês"),

  /// «Por fazer»: pendentes e em produção, de qualquer mês.
  toDo("Por fazer"),

  /// «Atrasadas»: passou o dia do prazo e ainda não foi enviada (`Order.isOverdueAt`).
  overdue("Atrasadas");

  const OrderQuickFilter(this.label);

  /// O texto da etiqueta no topo da lista.
  final String label;

  bool matches(Order o, DateTime now) => switch (this) {
    OrderQuickFilter.thisMonth =>
      o.status != OrderStatus.cancelled &&
          !o.createdAt.isBefore(DateTime(now.year, now.month)) &&
          o.createdAt.isBefore(DateTime(now.year, now.month + 1)),
    OrderQuickFilter.toDo => o.status == OrderStatus.pending || o.status == OrderStatus.inProduction,
    OrderQuickFilter.overdue => o.isOverdueAt(now),
  };
}
