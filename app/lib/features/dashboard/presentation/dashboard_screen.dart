import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/presentation/order_labels.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/orders/presentation/widgets/status_badge.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/costs/domain/fixed_cost.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/dashboard/domain/attention.dart';
import 'package:cubico_backoffice/features/dashboard/domain/month_summary.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/investment_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    final canSeeCosts = ref.watch(sessionProvider)?.canSeeCosts ?? false;
    final isAdmin = ref.watch(sessionProvider)?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard"),
        actions: [
          IconButton(
            tooltip: "A minha conta",
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => _showAccount(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        // nada de texto técnico: uma frase e o botão para tentar outra vez
        error: (error, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Não foi possível carregar as encomendas."),
              const SizedBox(height: 12),
              FilledButton(onPressed: () => ref.invalidate(ordersProvider), child: const Text("Tentar outra vez")),
            ],
          ),
        ),
        data: (list) {
          final now = DateTime.now();
          // este mês até hoje (sem as canceladas) e o mês anterior até ao mesmo dia
          final comparison = monthComparison(list, now);
          final month = comparison.current;
          final before = comparison.previous;
          final sales = month.sales;
          final profit = month.profit;
          // "mês passado até dia 29: 98,20 €" — o número sozinho não diz se é bom ou mau
          String vsBefore(String value) => "mês passado até dia ${comparison.previousLastDay}: $value";
          // os custos fixos do mês (Etsy Plus…), tirados ao lucro das encomendas.
          // Só o administrador os pede (ao colaborador, a API responderia 403).
          // null = ainda não chegaram ou falharam: mostra-se "—", nunca um 0 € que parece verdade.
          final List<FixedCost>? fixedList = canSeeCosts ? ref.watch(fixedCostsProvider).value : null;
          final double? fixedCosts = fixedList
              ?.where((c) => c.isActiveIn(now.year, now.month)) // só os que se pagam neste mês
              .fold<double>(0.0, (sum, c) => sum + c.monthlyValue);
          final double? netProfit = fixedCosts == null ? null : profit - fixedCosts;
          final pending = list
              .where((o) => o.status == OrderStatus.pending || o.status == OrderStatus.inProduction)
              .toList();
          final overdue = list.where((o) => o.isOverdueAt(now)).toList();
          // a lista de baixo: as por fazer e todas as atrasadas (também as prontas por enviar)
          final attention = attentionOrders(list, now);

          final isPhone = MediaQuery.sizeOf(context).width < 600;

          return ListView(
            padding: EdgeInsets.all(isPhone ? 12 : 24),
            children: [
              // LayoutBuilder: os cartões repartem a largura toda. Telemóvel: 2 por linha;
              // ecrã grande: linhas equilibradas (7 cartões = 4 + 3), sem um buraco à direita
              LayoutBuilder(
                builder: (context, constraints) {
                  final gap = isPhone ? 12.0 : 16.0;
                  final count = canSeeCosts ? 7 : 2;
                  final columns = kpiColumns(count, constraints.maxWidth, isPhone: isPhone, gap: gap);
                  // floorToDouble: um píxel a mais e o último cartão saltava de linha
                  final width = ((constraints.maxWidth - gap * (columns - 1)) / columns).floorToDouble();
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      if (canSeeCosts) ...[
                        _kpi(context, "Vendas do mês", euro(sales), width: width, note: vsBefore(euro(before.sales))),
                        // cor só no que precisa de atenção: o lucro só fica vermelho se for negativo
                        _kpi(
                          context,
                          "Lucro do mês",
                          euro(profit),
                          width: width,
                          color: profit < 0 ? AppColors.danger : null,
                          note: vsBefore(euro(before.profit)),
                        ),
                        _kpi(context, "Custos fixos do mês", fixedCosts == null ? "—" : euro(fixedCosts), width: width),
                        _kpi(
                          context,
                          "Lucro depois dos fixos",
                          netProfit == null ? "—" : euro(netProfit),
                          width: width,
                          color: netProfit != null && netProfit < 0 ? AppColors.danger : null,
                        ),
                        _kpi(
                          context,
                          "Encomendas do mês",
                          "${month.orders}",
                          width: width,
                          note: vsBefore("${before.orders}"),
                        ),
                      ],
                      _kpi(context, "Por fazer", "${pending.length}", width: width),
                      _kpi(
                        context,
                        "Atrasadas",
                        "${overdue.length}",
                        width: width,
                        color: overdue.isEmpty ? null : AppColors.danger,
                      ),
                    ],
                  );
                },
              ),
              // o gráfico tem o lucro: só para quem pode ver custos.
              // `...[ ]` põe os DOIS (espaço e cartão) dentro do if; sem ele,
              // o if só apanhava o SizedBox e o colaborador via o gráfico.
              if (canSeeCosts) ...[
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 24, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Vendas e lucro · últimos 14 dias", style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 16),
                        SizedBox(height: 240, child: _chart(list, compact: isPhone)),
                        const SizedBox(height: 8),
                        const Row(
                          children: [
                            _Legend(color: AppColors.orange, label: "Vendas"),
                            SizedBox(width: 16),
                            _Legend(color: AppColors.success, label: "Lucro"),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (isAdmin) ...[const SizedBox(height: 24), const InvestmentCard()],
              const SizedBox(height: 24),
              Text("Precisam de atenção", style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (attention.isEmpty)
                const Text("Nada por fazer. 🎉")
              else
                Card(
                  child: Column(
                    children: [
                      // já vem ordenada: as atrasadas primeiro, depois pelo prazo
                      for (final o in attention)
                        ListTile(
                          leading: Text(
                            "#${o.orderNumber}",
                            style: AppTextStyles.mono.copyWith(color: AppColors.orange, fontWeight: FontWeight.w700),
                          ),
                          title: Text(o.customerName),
                          subtitle: Text(
                            o.shipByDate == null
                                ? "Sem prazo"
                                : o.isOverdueAt(now)
                                ? "Prazo ${shortDate(o.shipByDate!)} · atrasada"
                                : "Prazo ${shortDate(o.shipByDate!)}",
                          ),
                          trailing: StatusBadge(o.status),
                          onTap: () => context.push("/orders/${o.id}"),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Um cartão com um número grande.
  Widget _kpi(
    BuildContext context,
    String label,
    String value, {
    Color? color,
    double width = 220,
    String? note, // linha pequena por baixo: a comparação com o mês anterior
  }) {
    return SizedBox(
      width: width,
      child: Card(
        margin: EdgeInsets.zero, // o espaço entre cartões é o do Wrap
        // altura mínima igual para todos: os cartões sem nota ficavam mais baixos
        // que os vizinhos e as linhas desalinhavam
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 104),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // o nome pode ir a 2 linhas ("Lucro depois dos fixos")
                Text(label, style: Theme.of(context).textTheme.bodySmall, maxLines: 2),
                const SizedBox(height: 6),
                // FittedBox: se o valor não couber (ex.: "1 234,56 €" num cartão
                // estreito), encolhe a letra em vez de partir ou cortar
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: AppTextStyles.mono.copyWith(fontSize: 24, fontWeight: FontWeight.w700, color: color),
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    note,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                    maxLines: 2,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Uma folha que sobe do fundo, com quem está a usar a app e o botão de sair.
  void _showAccount(BuildContext context, WidgetRef ref) {
    final user = ref.read(sessionProvider);
    if (user == null) return;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text(user.name[0])),
                title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text("${user.email} · ${user.isAdmin ? "Administrador" : "Colaborador"}"),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context); // fecha a folha
                  ref.read(sessionProvider.notifier).signOut();
                },
                icon: const Icon(Icons.logout),
                label: const Text("Terminar sessão"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// O gráfico: um ponto por dia, das vendas e do lucro.
  /// [compact]: telemóvel, com menos espaço para as datas por baixo.
  Widget _chart(List<Order> orders, {bool compact = false}) {
    // os últimos 14 dias; hoje só entra se já tiver encomendas (um 0 a meio do dia
    // desenhava uma queda que ainda não aconteceu)
    final days = chartDays(orders, DateTime.now());
    final start = days.first.day;

    final sales = [for (var i = 0; i < days.length; i++) FlSpot(i.toDouble(), days[i].sales)];
    final profit = [for (var i = 0; i < days.length; i++) FlSpot(i.toDouble(), days[i].profit)];

    LineChartBarData line(List<FlSpot> spots, Color color) => LineChartBarData(
      spots: spots,
      color: color,
      barWidth: 2.5,
      // retas de dia a dia, com um ponto em cada dia: a curva "suavizada" desenhava
      // subidas e descidas entre os dias que não aconteceram
      isCurved: false,
      dotData: FlDotData(
        getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(radius: 3, color: color, strokeWidth: 0),
      ),
    );

    return LineChart(
      LineChartData(
        minY: 0,
        lineBarsData: [line(sales, AppColors.orange), line(profit, AppColors.success)],
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        // a caixinha que aparece ao passar por cima: valores em euros, com 2 casas
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.black,
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  "${s.barIndex == 0 ? "Vendas" : "Lucro"}: ${euro(s.y)}",
                  TextStyle(
                    color: s.barIndex == 0 ? AppColors.orange : AppColors.successOnDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (value, meta) => Text("${value.toInt()} €", style: const TextStyle(fontSize: 11)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              // um dia sim, um dia não, para os textos não se atropelarem;
              // no telemóvel, de 4 em 4 dias (7 datas não cabiam em ~300 px)
              interval: compact ? 4 : 2,
              // o fl_chart desenha sempre também a última data (dia 13), fora do intervalo:
              // ficava colada à anterior ("24 nov26 nov"). Só se escrevem as do intervalo.
              getTitlesWidget: (value, meta) {
                final step = compact ? 4 : 2;
                if (value.toInt() % step != 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    shortDate(start.add(Duration(days: value.toInt()))),
                    style: const TextStyle(fontSize: 11),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Um quadradinho de cor com o nome da linha.
class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, color: color),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}
