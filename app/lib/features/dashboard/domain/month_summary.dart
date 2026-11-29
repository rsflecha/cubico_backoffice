import 'dart:math';

import 'package:cubico_backoffice/features/orders/domain/order.dart';

/// Os números de um período: encomendas (sem as canceladas), vendas e lucro.
class PeriodTotals {
  const PeriodTotals({required this.orders, required this.sales, required this.profit});

  final int orders;
  final double sales;
  final double profit;
}

/// Este mês até hoje, e o mês anterior até ao mesmo dia (comparar o mês inteiro
/// de outubro com 10 dias de novembro fazia novembro parecer sempre pior).
class MonthComparison {
  const MonthComparison({required this.current, required this.previous, required this.previousLastDay});

  final PeriodTotals current;
  final PeriodTotals previous;

  /// Até que dia se contou o mês anterior (a 31 de março, fevereiro só tem 28).
  final int previousLastDay;
}

/// Soma as encomendas criadas entre [from] (incluído) e [until] (excluído).
/// As canceladas não contam como encomenda; o total e o lucro delas já são 0.
PeriodTotals _totals(List<Order> orders, DateTime from, DateTime until) {
  final inPeriod = orders.where((o) =>
      !o.createdAt.isBefore(from) && o.createdAt.isBefore(until) && o.status != OrderStatus.cancelled);
  return PeriodTotals(
    orders: inPeriod.length,
    sales: inPeriod.fold(0.0, (sum, o) => sum + o.total),
    profit: inPeriod.fold(0.0, (sum, o) => sum + o.profit),
  );
}

MonthComparison monthComparison(List<Order> orders, DateTime now) {
  final monthStart = DateTime(now.year, now.month);
  final nextMonth = DateTime(now.year, now.month + 1); // o Dart passa dezembro + 1 para janeiro
  final previousStart = DateTime(now.year, now.month - 1);
  // o dia 0 de um mês é o último dia do mês anterior
  final daysInPrevious = DateTime(now.year, now.month, 0).day;
  final lastDay = min(now.day, daysInPrevious);
  return MonthComparison(
    current: _totals(orders, monthStart, nextMonth),
    previous: _totals(orders, previousStart, DateTime(previousStart.year, previousStart.month, lastDay + 1)),
    previousLastDay: lastDay,
  );
}

/// Um dia do gráfico.
class ChartDay {
  const ChartDay({required this.day, required this.sales, required this.profit});

  final DateTime day;
  final double sales;
  final double profit;
}

/// Os dias do gráfico: os últimos 14, a acabar hoje.
/// O dia de hoje só entra se já tiver encomendas: a meio do dia, um 0 parecia
/// uma queda a pique que ainda não aconteceu.
List<ChartDay> chartDays(List<Order> orders, DateTime now, {int days = 14}) {
  final today = DateTime(now.year, now.month, now.day);
  final start = DateTime(today.year, today.month, today.day - (days - 1));
  final result = <ChartDay>[];
  for (var i = 0; i < days; i++) {
    final day = DateTime(start.year, start.month, start.day + i);
    final totals = _totals(orders, day, DateTime(day.year, day.month, day.day + 1));
    if (day == today && totals.orders == 0) break;
    result.add(ChartDay(day: day, sales: totals.sales, profit: totals.profit));
  }
  return result;
}

/// Os totais dos últimos [days] dias (hoje incluído) e dos [days] dias antes desses,
/// para o cabeçalho do gráfico dizer se o período foi melhor ou pior que o anterior.
({PeriodTotals current, PeriodTotals previous}) periodTotals(List<Order> orders, DateTime now, {required int days}) {
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final start = DateTime(now.year, now.month, now.day - (days - 1));
  final previousStart = DateTime(start.year, start.month, start.day - days);
  return (current: _totals(orders, start, tomorrow), previous: _totals(orders, previousStart, start));
}

/// O passo da escala do gráfico: um número redondo (1, 2 ou 5 × 10ⁿ) que dá
/// cerca de 4 linhas até [maxValue]. Nunca menos de 1 € (e 10 € quando não há vendas).
double niceStep(double maxValue) {
  if (maxValue <= 0) return 10;
  final raw = maxValue / 4;
  final magnitude = pow(10, (log(raw) / ln10).floor()).toDouble();
  for (final m in const [1, 2, 5, 10]) {
    final step = m * magnitude;
    if (step >= raw) return max(1, step);
  }
  return max(1, 10 * magnitude);
}

/// Quantos cartões de números por linha.
/// Telemóvel: 2. Ecrã maior: os que couberem com pelo menos [minWidth] px,
/// repartidos por igual entre as linhas (7 cartões ficam 4 + 3, e não 6 + 1).
int kpiColumns(int count, double width, {bool isPhone = false, double minWidth = 200, double gap = 16}) {
  if (count <= 0) return 1;
  if (isPhone) return min(2, count);
  final fit = max(1, ((width + gap) / (minWidth + gap)).floor());
  if (count <= fit) return count;
  final rows = (count / fit).ceil();
  return (count / rows).ceil();
}
