import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/costs/domain/fixed_cost.dart';
import 'package:cubico_backoffice/features/costs/domain/sales_channel.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/dashboard/domain/attention.dart';
import 'package:cubico_backoffice/features/dashboard/domain/dashboard_insights.dart';
import 'package:cubico_backoffice/features/dashboard/domain/month_summary.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/investment_card.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/sales_chart.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/channel_donut.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/dashboard_panel.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/equal_height_row.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/kpi_card.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/recent_activity_list.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/top_products_bars.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/domain/order_quick_filter.dart';
import 'package:cubico_backoffice/features/orders/presentation/order_labels.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/orders/presentation/widgets/status_badge.dart';
import 'package:cubico_backoffice/features/products/domain/product.dart';
import 'package:cubico_backoffice/features/products/presentation/products_providers.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Dashboard v2 (esboço em docs/ecras/dashboard-v2-esboco.md): números (KPIs), gráfico de área,
/// atividade recente, vendas por canal, produtos mais vendidos, o que precisa de atenção e o
/// investimento. Cores só do tema (`colorScheme` e `AppStatusColors`).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  /// A partir desta largura (do conteúdo, sem a barra lateral) os cartões grandes vão aos pares.
  static const _twoColumns = 900.0;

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
            tooltip: "Atualizar",
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(ordersProvider);
              if (canSeeCosts) ref.invalidate(fixedCostsProvider);
              if (isAdmin) ref.invalidate(investmentSummaryProvider);
            },
          ),
          IconButton(
            tooltip: "A minha conta",
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => _showAccount(context, ref),
          ),
          const SizedBox(width: AppSpacing.sm),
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
              const SizedBox(height: AppSpacing.md),
              FilledButton(onPressed: () => ref.invalidate(ordersProvider), child: const Text("Tentar outra vez")),
            ],
          ),
        ),
        data: (list) => _Body(orders: list, canSeeCosts: canSeeCosts, isAdmin: isAdmin),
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
              const SizedBox(height: AppSpacing.md),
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
}

/// O conteúdo, já com as encomendas carregadas.
class _Body extends ConsumerWidget {
  const _Body({required this.orders, required this.canSeeCosts, required this.isAdmin});

  final List<Order> orders;
  final bool canSeeCosts;
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isPhone = MediaQuery.sizeOf(context).width < 600;
    const gap = SizedBox(height: AppSpacing.lg);

    // os nomes dos canais e dos produtos (os números das contas vêm só das encomendas)
    final channels = ref.watch(salesChannelsProvider).value ?? const <SalesChannel>[];
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    final variants = ref.watch(allVariantsProvider);
    String channelName(int? id) =>
        id == null ? "Outros" : channels.where((c) => c.id == id).firstOrNull?.name ?? "Canal $id";
    String productName(int? id) =>
        id == null ? "Produto apagado" : products.where((p) => p.id == id).firstOrNull?.name ?? "Produto $id";

    final kpis = _Kpis(orders: orders, now: now, canSeeCosts: canSeeCosts, compact: isPhone);

    final chart = Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 24, 12),
        child: SalesChart(orders: orders, compact: isPhone),
      ),
    );

    final activity = DashboardPanel(
      title: "Atividade recente",
      trailing: TextButton(onPressed: () => context.go("/orders"), child: const Text("Ver todas")),
      child: RecentActivityList(
        items: recentActivity(orders, limit: isPhone ? 5 : 6),
        now: now,
        showMoney: canSeeCosts,
        onOpen: (o) => context.push("/orders/${o.id}"),
      ),
    );

    final donut = DashboardPanel(
      title: "Vendas por canal",
      subtitle: monthYearText(now),
      child: ChannelDonut(channels: salesByChannel(orders, now), channelName: channelName),
    );

    final bars = DashboardPanel(
      title: "Produtos mais vendidos",
      subtitle: monthYearText(now),
      // sem as variantes não se sabe de que produto é cada linha: esperar, nunca «Produto apagado» a mais
      child: variants.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, s) => Row(
          children: [
            const Expanded(child: Text("Não foi possível carregar os produtos.")),
            TextButton(onPressed: () => ref.invalidate(allVariantsProvider), child: const Text("Tentar outra vez")),
          ],
        ),
        data: (vs) => TopProductsBars(
          products: topProducts(orders, now, {for (final v in vs) v.id: v.productId}),
          productName: productName,
          showMoney: canSeeCosts,
        ),
      ),
    );

    final attention = _Attention(orders: orders, now: now);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= DashboardScreen._twoColumns;
        // dois cartões lado a lado no ecrã grande, com a altura do mais alto (pedido do
        // Rui, 2026-11-29); um por baixo do outro no estreito
        Widget pair(Widget a, Widget b, {int flexA = 1, int flexB = 1}) => wide
            ? EqualHeightRow(flexes: [flexA, flexB], gap: AppSpacing.lg, children: [a, b])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, gap, b]);

        return ListView(
          padding: EdgeInsets.all(isPhone ? AppSpacing.md : AppSpacing.xl),
          children: [
            Text(
              "Como está a loja em ${monthYearText(now)}",
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.md),
            kpis,
            gap,
            // no ecrã estreito, o que pede ação sobe logo para baixo dos números
            if (!wide) ...[attention, gap],
            // o gráfico, o donut e os euros: só para quem pode ver custos
            if (canSeeCosts) pair(chart, activity, flexA: 2) else activity,
            gap,
            if (canSeeCosts) pair(donut, bars) else bars,
            if (wide) ...[gap, if (isAdmin) pair(attention, const InvestmentCard()) else attention],
            if (!wide && isAdmin) ...[gap, const InvestmentCard()],
          ],
        );
      },
    );
  }
}

/// Os cartões de números. Administrador: 8 (4 + 4 no ecrã grande); colaborador: 2, sem euros.
class _Kpis extends ConsumerWidget {
  const _Kpis({required this.orders, required this.now, required this.canSeeCosts, required this.compact});

  final List<Order> orders;
  final DateTime now;
  final bool canSeeCosts;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // este mês até hoje (sem as canceladas) e o mês anterior até ao mesmo dia
    final comparison = monthComparison(orders, now);
    final month = comparison.current;
    final before = comparison.previous;
    // "mês passado até dia 29: 98,20 €" — o número sozinho não diz se é bom ou mau
    String vsBefore(String value) => "mês passado até dia ${comparison.previousLastDay}: $value";
    // os custos fixos do mês (Etsy Plus…), tirados ao lucro das encomendas. Só o administrador
    // os pede (ao colaborador a API responderia 403). null = ainda não chegaram: «—», nunca 0 €.
    final List<FixedCost>? fixedList = canSeeCosts ? ref.watch(fixedCostsProvider).value : null;
    final double? fixedCosts = fixedList
        ?.where((c) => c.isActiveIn(now.year, now.month))
        .fold<double>(0.0, (sum, c) => sum + c.monthlyValue);
    final double? netProfit = fixedCosts == null ? null : month.profit - fixedCosts;
    final avg = averageOrderValue(month);
    final avgBefore = averageOrderValue(before);
    final pending = orders.where((o) => o.status == OrderStatus.pending || o.status == OrderStatus.inProduction);
    final overdue = orders.where((o) => o.isOverdueAt(now)).length;

    // tocar num número abre a lista que está por trás dele, com o filtro da MESMA regra
    // (order_quick_filter.dart): o número do cartão e o tamanho da lista batem
    void openOrders(OrderQuickFilter filter) {
      ref.read(orderQuickFilterProvider.notifier).select(filter);
      context.go("/orders");
    }

    void thisMonth() => openOrders(OrderQuickFilter.thisMonth);

    final cards = <Widget>[
      if (canSeeCosts) ...[
        KpiCard(
          label: "Vendas do mês",
          value: euro(month.sales),
          icon: Icons.euro,
          note: vsBefore(euro(before.sales)),
          trendPct: changePct(month.sales, before.sales),
          compact: compact,
          onTap: thisMonth,
        ),
        KpiCard(
          label: "Lucro do mês",
          value: euro(month.profit),
          icon: Icons.savings_outlined,
          note: vsBefore(euro(before.profit)),
          trendPct: changePct(month.profit, before.profit),
          negative: month.profit < 0,
          compact: compact,
          onTap: thisMonth,
        ),
        KpiCard(
          label: "Encomendas do mês",
          value: "${month.orders}",
          icon: Icons.shopping_bag_outlined,
          note: vsBefore("${before.orders}"),
          trendPct: changePct(month.orders.toDouble(), before.orders.toDouble()),
          compact: compact,
          onTap: thisMonth,
        ),
        KpiCard(
          label: "Valor médio por encomenda",
          value: avg == null ? "—" : euro(avg),
          icon: Icons.sell_outlined,
          note: avgBefore == null ? null : vsBefore(euro(avgBefore)),
          trendPct: avg == null || avgBefore == null ? null : changePct(avg, avgBefore),
          compact: compact,
          onTap: thisMonth,
        ),
        KpiCard(
          label: "Custos fixos do mês",
          value: fixedCosts == null ? "—" : euro(fixedCosts),
          icon: Icons.receipt_outlined,
          compact: compact,
          onTap: () => context.go("/costs?tab=fixos"), // Custos e preços → Margens e custos fixos
        ),
        KpiCard(
          label: "Lucro depois dos fixos",
          value: netProfit == null ? "—" : euro(netProfit),
          icon: Icons.account_balance_wallet_outlined,
          negative: netProfit != null && netProfit < 0,
          compact: compact,
          onTap: thisMonth,
        ),
      ],
      KpiCard(
        label: "Por fazer",
        value: "${pending.length}",
        icon: Icons.print_outlined,
        compact: compact,
        onTap: () => openOrders(OrderQuickFilter.toDo),
      ),
      KpiCard(
        label: "Atrasadas",
        value: "$overdue",
        icon: Icons.schedule,
        alert: overdue > 0,
        compact: compact,
        onTap: () => openOrders(OrderQuickFilter.overdue),
      ),
    ];

    // LayoutBuilder: os cartões repartem a largura toda, em linhas equilibradas (8 = 4 + 4)
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = compact ? AppSpacing.md : AppSpacing.lg;
        // letra muito grande no telemóvel: 1 por linha, para os números não encolherem demais
        final bigText = MediaQuery.textScalerOf(context).scale(14) > 21;
        final columns = compact && bigText
            ? 1
            : kpiColumns(cards.length, constraints.maxWidth, isPhone: compact, minWidth: 220, gap: gap);
        // floorToDouble: um píxel a mais e o último cartão saltava de linha
        final width = ((constraints.maxWidth - gap * (columns - 1)) / columns).floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final c in cards) SizedBox(width: width, child: c)],
        );
      },
    );
  }
}

/// «Precisam de atenção»: as por fazer e todas as atrasadas (também as prontas por enviar).
class _Attention extends StatelessWidget {
  const _Attention({required this.orders, required this.now});

  final List<Order> orders;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final list = attentionOrders(orders, now);
    return DashboardPanel(
      title: "Precisam de atenção",
      child: list.isEmpty
          ? Row(
              children: [
                Icon(Icons.check_circle_outline, color: AppStatusColors.of(context).success),
                const SizedBox(width: AppSpacing.sm),
                const Text("Nada por fazer."),
              ],
            )
          : Column(
              children: [
                // já vem ordenada: as atrasadas primeiro, depois pelo prazo
                for (final o in list)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(
                      "#${o.orderNumber}",
                      style: AppTextStyles.mono.copyWith(color: scheme.secondary, fontWeight: FontWeight.w700),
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
    );
  }
}
