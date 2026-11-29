import 'package:cubico_backoffice/features/dashboard/domain/dashboard_insights.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/channel_donut.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/kpi_card.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/recent_activity_list.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/top_products_bars.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Os componentes do Dashboard v2: o que escrevem, e que a cor nunca é a única pista.

Future<void> _show(WidgetTester tester, Widget child, {double width = 800}) async {
  tester.view.physicalSize = Size(width, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child))));
  await tester.pumpAndSettle();
}

void main() {
  group("KPI", () {
    testWidgets("subiu: seta para cima e «+» escritos", (tester) async {
      await _show(tester, const KpiCard(label: "Vendas", value: "150,00 €", icon: Icons.euro, trendPct: 50));
      expect(find.text("+50,0 % vs mês passado"), findsOneWidget);
      expect(find.byIcon(Icons.trending_up), findsOneWidget);
    });

    testWidgets("desceu: «−» e seta para baixo", (tester) async {
      await _show(tester, const KpiCard(label: "Vendas", value: "50,00 €", icon: Icons.euro, trendPct: -50));
      expect(find.text("−50,0 % vs mês passado"), findsOneWidget);
      expect(find.byIcon(Icons.trending_down), findsOneWidget);
    });

    testWidgets("sem tendência: não aparece seta nenhuma", (tester) async {
      await _show(tester, const KpiCard(label: "Por fazer", value: "3", icon: Icons.print_outlined));
      expect(find.byIcon(Icons.trending_up), findsNothing);
      expect(find.byIcon(Icons.trending_down), findsNothing);
    });

    testWidgets("em alerta: o cartão usa o errorContainer do tema", (tester) async {
      await _show(tester, const KpiCard(label: "Atrasadas", value: "1", icon: Icons.schedule, alert: true));
      final card = tester.widget<Card>(find.byType(Card));
      final scheme = Theme.of(tester.element(find.byType(Card))).colorScheme;
      expect(card.color, scheme.errorContainer);
    });

    testWidgets("no telemóvel a linha pequena some, a tendência fica (sem o «vs…»)", (tester) async {
      await _show(
        tester,
        const KpiCard(label: "Vendas", value: "1", icon: Icons.euro, note: "mês passado: 0", trendPct: 10, compact: true),
      );
      expect(find.text("mês passado: 0"), findsNothing);
      expect(find.text("+10,0 %"), findsOneWidget);
    });
  });

  group("donut por canal", () {
    String name(int? id) => switch (id) {
      1 => "Etsy",
      2 => "Instagram",
      _ => "Outros",
    };

    testWidgets("cada canal com nome, % e valor, e a frase de resumo", (tester) async {
      await _show(
        tester,
        ChannelDonut(
          channels: const [
            ChannelSales(channelId: 1, sales: 75, orders: 3),
            ChannelSales(channelId: 2, sales: 25, orders: 1),
          ],
          channelName: name,
        ),
      );
      expect(find.text("Etsy"), findsOneWidget);
      expect(find.text("75,0 %"), findsOneWidget);
      expect(find.text("100,00 €"), findsOneWidget); // o total ao centro
      expect(find.text("4 encomendas"), findsOneWidget);
      expect(find.text("Etsy fez 75,0 % das vendas do mês."), findsOneWidget);
    });

    testWidgets("sem vendas: uma frase, nunca um donut vazio", (tester) async {
      await _show(tester, ChannelDonut(channels: const [], channelName: name));
      expect(find.text("Ainda sem vendas este mês."), findsOneWidget);
    });

    testWidgets("ecrã estreito: a legenda passa para baixo sem rebentar", (tester) async {
      await _show(
        tester,
        ChannelDonut(channels: const [ChannelSales(channelId: 1, sales: 10, orders: 1)], channelName: name),
        width: 320,
      );
      expect(tester.takeException(), isNull);
      expect(find.text("Etsy"), findsOneWidget);
    });
  });

  group("produtos mais vendidos", () {
    const products = [ProductSales(productId: 1, units: 7, sales: 84), ProductSales(productId: 2, units: 2, sales: 20)];
    String name(int? id) => id == 1 ? "Suporte F1" : "Árvore";

    testWidgets("administrador: unidades e euros escritos", (tester) async {
      await _show(tester, TopProductsBars(products: products, productName: name));
      expect(find.text("7 un. · 84,00 €"), findsOneWidget);
    });

    testWidgets("colaborador: só unidades", (tester) async {
      await _show(tester, TopProductsBars(products: products, productName: name, showMoney: false));
      expect(find.text("7 un."), findsOneWidget);
      expect(find.textContaining("€"), findsNothing);
    });
  });

  group("atividade recente", () {
    final now = DateTime(2026, 11, 29, 15);
    Order order(DateTime updated, DateTime created) => Order(
      id: 1,
      orderNumber: 1842,
      channelId: 1,
      customerName: "Ana Martins",
      createdAt: created,
      updatedAt: updated,
      lines: const [OrderLine(id: 1, variantId: 1, unitPrice: 24, unitCost: 2)],
    );

    testWidgets("nova: número, cliente, há quanto tempo e valor; tocar abre", (tester) async {
      final t = DateTime(2026, 11, 29, 13);
      Order? opened;
      await _show(
        tester,
        RecentActivityList(
          items: [ActivityItem(order: order(t, t), isNew: true)],
          now: now,
          onOpen: (o) => opened = o,
        ),
      );
      expect(find.text("#1842 · Ana Martins"), findsOneWidget);
      expect(find.text("Nova · há 2 h · 24,00 €"), findsOneWidget);
      await tester.tap(find.text("#1842 · Ana Martins"));
      expect(opened?.orderNumber, 1842);
    });

    testWidgets("colaborador: sem euros", (tester) async {
      final t = DateTime(2026, 11, 28, 10);
      await _show(
        tester,
        RecentActivityList(
          items: [ActivityItem(order: order(t, DateTime(2026, 11, 20)), isNew: false)],
          now: now,
          onOpen: (_) {},
          showMoney: false,
        ),
      );
      expect(find.text("Atualizada · ontem"), findsOneWidget);
    });
  });
}
