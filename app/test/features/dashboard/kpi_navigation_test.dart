import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/costs/domain/fixed_cost.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_screen.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/dashboard_screen.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/widgets/kpi_card.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/domain/order_quick_filter.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/purchases/domain/investment_summary.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Tocar num KPI do Dashboard leva à lista que está por trás do número.

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui", email: "rui@teste.pt", role: UserRole.admin);
}

class _Staff extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 2, name: "Ana", email: "ana@teste.pt", role: UserRole.staff);
}

/// Abre o Dashboard num router pequeno; devolve o container e onde se foi parar.
Future<(ProviderContainer, GoRouter)> _open(WidgetTester tester, SessionNotifier Function() session) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: "/dashboard",
    routes: [
      GoRoute(path: "/dashboard", builder: (context, state) => const DashboardScreen()),
      GoRoute(path: "/orders", builder: (context, state) => const Text("lista de encomendas")),
      GoRoute(path: "/costs", builder: (context, state) => Text("custos ${state.uri.queryParameters["tab"]}")),
    ],
  );
  final container = ProviderContainer(overrides: [
    sessionProvider.overrideWith(session),
    ordersProvider.overrideWith((ref) async => <Order>[]),
    fixedCostsProvider.overrideWith((ref) async => <FixedCost>[]),
    investmentSummaryProvider.overrideWith(
      (ref) async => InvestmentSummary(
        since: DateTime(2026, 3, 5),
        invested: const InvestedBreakdown(total: 0, filament: 0, component: 0, other: 0),
        sales: 0,
        ordersProfit: 0,
        fixedCosts: 0,
        fixedCostsUnconfirmed: 0,
        profit: 0,
        recoveredPct: 0,
        waste: const InvestmentWaste(boughtG: 0, stockG: 0, soldG: 0, grams: 0, euros: 0),
      ),
    ),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp.router(routerConfig: router)));
  await tester.pumpAndSettle();
  return (container, router);
}

void main() {
  testWidgets("um KPI com ação é um botão; sem ação, não", (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          KpiCard(label: "Atrasadas", value: "2", icon: Icons.schedule, onTap: () => taps++),
          const KpiCard(label: "Outro", value: "1", icon: Icons.euro),
        ]),
      ),
    ));
    await tester.tap(find.text("Atrasadas"));
    expect(taps, 1);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget); // só o que abre alguma coisa
  });

  final cases = {
    "Vendas do mês": OrderQuickFilter.thisMonth,
    "Lucro do mês": OrderQuickFilter.thisMonth,
    "Encomendas do mês": OrderQuickFilter.thisMonth,
    "Valor médio por encomenda": OrderQuickFilter.thisMonth,
    "Lucro depois dos fixos": OrderQuickFilter.thisMonth,
    "Por fazer": OrderQuickFilter.toDo,
    "Atrasadas": OrderQuickFilter.overdue,
  };
  for (final MapEntry(key: label, value: filter) in cases.entries) {
    testWidgets("«$label» abre as Encomendas com o filtro «${filter.label}»", (tester) async {
      final (container, _) = await _open(tester, _Admin.new);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text("lista de encomendas"), findsOneWidget);
      expect(container.read(orderQuickFilterProvider), filter);
    });
  }

  testWidgets("«Custos fixos do mês» abre Custos e preços no separador dos custos fixos", (tester) async {
    await _open(tester, _Admin.new);
    await tester.tap(find.text("Custos fixos do mês"));
    await tester.pumpAndSettle();
    expect(find.text("custos fixos"), findsOneWidget);
  });

  test("o endereço ?tab=fixos abre o separador «Margens e custos fixos» (o 7.º)", () {
    expect(CostsScreen.tabFromQuery("fixos"), 6);
    expect(CostsScreen.tabFromQuery(null), 0);
    expect(CostsScreen.tabFromQuery("outra-coisa"), 0);
  });

  testWidgets("o colaborador: «Atrasadas» também abre a lista", (tester) async {
    final (container, _) = await _open(tester, _Staff.new);
    await tester.tap(find.text("Atrasadas"));
    await tester.pumpAndSettle();
    expect(container.read(orderQuickFilterProvider), OrderQuickFilter.overdue);
  });
}
