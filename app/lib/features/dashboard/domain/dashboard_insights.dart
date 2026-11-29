import 'package:cubico_backoffice/features/dashboard/domain/month_summary.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';

/// As contas dos cartões novos do Dashboard (v2). Só com as encomendas que a app já tem:
/// nada aqui pede dados à API. Testadas em test/features/dashboard/dashboard_insights_test.dart.

/// Quanto mudou face ao período anterior, em %. null quando a conta não diz nada:
/// sem nada antes (seria +∞ %) ou com o anterior negativo (o sinal ficava trocado).
double? changePct(double current, double previous) {
  if (previous <= 0) return null;
  return (current - previous) / previous * 100;
}

/// Vendas a dividir pelas encomendas (as canceladas já não contam no [PeriodTotals]).
double? averageOrderValue(PeriodTotals totals) => totals.orders == 0 ? null : totals.sales / totals.orders;

/// As encomendas que contam neste mês (até hoje): criadas neste mês e não canceladas.
Iterable<Order> _thisMonth(List<Order> orders, DateTime now) {
  final start = DateTime(now.year, now.month);
  final next = DateTime(now.year, now.month + 1);
  return orders.where(
    (o) => !o.createdAt.isBefore(start) && o.createdAt.isBefore(next) && o.status != OrderStatus.cancelled,
  );
}

/// Uma fatia do donut «Vendas por canal».
class ChannelSales {
  const ChannelSales({required this.channelId, required this.sales, required this.orders});

  final int? channelId; // null = «Outros» (os canais mais pequenos juntos)
  final double sales;
  final int orders;
}

/// Vendas deste mês por canal, da maior para a menor. Mais de [maxSlices] canais:
/// os mais pequenos juntam-se numa fatia «Outros» (um donut com muitas fatias não se lê).
/// Canais com 0 € ficam de fora (uma fatia de 0 % não se vê).
List<ChannelSales> salesByChannel(List<Order> orders, DateTime now, {int maxSlices = 4}) {
  final sales = <int, double>{};
  final count = <int, int>{};
  for (final o in _thisMonth(orders, now)) {
    sales[o.channelId] = (sales[o.channelId] ?? 0) + o.total;
    count[o.channelId] = (count[o.channelId] ?? 0) + 1;
  }
  final all = [
    for (final id in sales.keys)
      if (sales[id]! > 0) ChannelSales(channelId: id, sales: sales[id]!, orders: count[id]!),
  ]..sort((a, b) => b.sales.compareTo(a.sales));
  if (all.length <= maxSlices) return all;

  final kept = all.take(maxSlices - 1).toList();
  final rest = all.skip(maxSlices - 1);
  return [
    ...kept,
    ChannelSales(
      channelId: null,
      sales: rest.fold(0.0, (s, c) => s + c.sales),
      orders: rest.fold(0, (s, c) => s + c.orders),
    ),
  ];
}

/// Uma barra de «Produtos mais vendidos».
class ProductSales {
  const ProductSales({required this.productId, required this.units, required this.sales});

  final int? productId; // null = variante que já não existe
  final int units;
  final double sales; // o que se vendeu dele (preço × quantidade − desconto), sem portes
}

/// Os produtos mais vendidos deste mês, por unidades (empate: mais euros primeiro).
/// As variantes do mesmo produto juntam-se ([variantToProduct]: id da variante → id do produto).
List<ProductSales> topProducts(
  List<Order> orders,
  DateTime now,
  Map<int, int> variantToProduct, {
  int limit = 5,
}) {
  final units = <int?, int>{};
  final sales = <int?, double>{};
  for (final o in _thisMonth(orders, now)) {
    for (final l in o.lines) {
      final product = variantToProduct[l.variantId];
      units[product] = (units[product] ?? 0) + l.quantity;
      sales[product] = (sales[product] ?? 0) + l.quantity * l.unitPrice - l.discount;
    }
  }
  final all = [
    for (final id in units.keys) ProductSales(productId: id, units: units[id]!, sales: sales[id]!),
  ]..sort((a, b) {
      final byUnits = b.units.compareTo(a.units);
      return byUnits != 0 ? byUnits : b.sales.compareTo(a.sales);
    });
  return all.take(limit).toList();
}

/// Uma linha de «Atividade recente».
class ActivityItem {
  const ActivityItem({required this.order, required this.isNew});

  final Order order;

  /// true = encomenda nova (nunca mexida depois de criada); false = atualizada.
  final bool isNew;
}

/// As encomendas mexidas há menos tempo. Sem o histórico (order_events) não se sabe
/// O QUE mudou: só que é nova ou que foi atualizada, e o estado em que está agora.
List<ActivityItem> recentActivity(List<Order> orders, {int limit = 6}) {
  final sorted = [...orders]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return [
    for (final o in sorted.take(limit))
      // até 1 minuto: a API pode gravar o updated_at uns segundos depois de criar (linhas, cliente)
      ActivityItem(order: o, isNew: o.updatedAt.difference(o.createdAt).inSeconds.abs() < 60),
  ];
}

/// «agora», «há 5 min», «há 2 h», «ontem», «há 4 dias» e, a partir de uma semana, «01/11».
/// «ontem» conta pelo calendário: às 9h, uma encomenda das 23h de ontem é «ontem».
String timeAgo(DateTime then, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(then.year, then.month, then.day);
  final days = today.difference(day).inDays;
  if (days == 0) {
    final diff = now.difference(then);
    if (diff.inMinutes < 1) return "agora";
    if (diff.inHours < 1) return "há ${diff.inMinutes} min";
    return "há ${diff.inHours} h";
  }
  if (days == 1) return "ontem";
  if (days < 7) return "há $days dias";
  String two(int n) => n.toString().padLeft(2, "0");
  return "${two(then.day)}/${two(then.month)}";
}
