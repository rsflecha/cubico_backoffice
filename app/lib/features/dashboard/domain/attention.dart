import 'package:cubico_backoffice/features/orders/domain/order.dart';

/// As encomendas da lista "Precisam de atenção" do Dashboard:
/// as por fazer (pendentes e em produção) e TODAS as atrasadas, incluindo as
/// prontas que ainda não foram enviadas. Assim, cada encomenda contada no
/// cartão "Atrasadas" aparece também na lista.
///
/// Ordem: atrasadas primeiro; depois o prazo mais próximo; sem prazo no fim.
List<Order> attentionOrders(List<Order> orders, DateTime now) {
  final list = orders
      .where((o) =>
          o.status == OrderStatus.pending ||
          o.status == OrderStatus.inProduction ||
          o.isOverdueAt(now))
      .toList();
  list.sort((a, b) {
    final lateA = a.isOverdueAt(now), lateB = b.isOverdueAt(now);
    if (lateA != lateB) return lateA ? -1 : 1;
    final da = a.shipByDate, db = b.shipByDate;
    if (da == null && db == null) return 0;
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  });
  return list;
}
