import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/costs/domain/fixed_cost.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/dashboard_screen.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/investment_card.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/purchases/domain/investment_summary.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// O cartão "Investimento e retorno" e o seu lugar no Dashboard.

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui", email: "rui@teste.pt", role: UserRole.admin);
}

class _Staff extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 2, name: "Ana", email: "ana@teste.pt", role: UserRole.staff);
}

InvestmentSummary _summary({double pct = 30, InvestmentWaste? waste, int unconfirmed = 0}) => InvestmentSummary(
  since: DateTime(2026, 3, 5),
  invested: const InvestedBreakdown(total: 500, filament: 300, component: 120, other: 80),
  sales: 400,
  ordersProfit: 180,
  fixedCosts: 30,
  fixedCostsUnconfirmed: unconfirmed,
  profit: 150,
  recoveredPct: pct,
  waste: waste ?? const InvestmentWaste(boughtG: 5000, stockG: 3000, soldG: 1800, grams: 200, euros: 4.5),
);

Future<void> _openCard(WidgetTester tester, InvestmentSummary summary, {bool fails = false}) async {
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionProvider.overrideWith(_Admin.new),
        investmentSummaryProvider.overrideWith((ref) async {
          if (fails) throw Exception("sem rede");
          return summary;
        }),
      ],
      child: const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: InvestmentCard()))),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("mostra o retorno recuperado, o início e o desperdício", (tester) async {
    await _openCard(tester, _summary(pct: 30));
    expect(find.text("Investimento e retorno"), findsOneWidget);
    expect(find.textContaining("Recuperado 30,0 %"), findsOneWidget);
    expect(find.textContaining("desde março de 2026"), findsOneWidget);
    expect(find.textContaining("200 g ≈ 4,50 €"), findsOneWidget);
  });

  testWidgets("com descontos: aparecem na nota do investido", (tester) async {
    await _openCard(
      tester,
      _summary().copyWith(
        invested: const InvestedBreakdown(total: 490, filament: 300, component: 120, other: 80, discount: 10),
      ),
    );
    expect(find.textContaining("descontos −10,00 €"), findsOneWidget);
  });

  testWidgets("sem descontos: a nota não fala deles", (tester) async {
    await _openCard(tester, _summary());
    expect(find.textContaining("descontos"), findsNothing);
  });

  testWidgets("desperdício negativo: traço e aviso, sem gramas", (tester) async {
    await _openCard(
      tester,
      _summary(waste: const InvestmentWaste(boughtG: 100, stockG: 90, soldG: 50, reason: "negative")),
    );
    expect(find.text("—"), findsWidgets);
    expect(find.textContaining("faltam compras ou o acerto"), findsOneWidget);
    expect(find.textContaining(" g ≈"), findsNothing);
  });

  testWidgets("faltam acertos: diz quantos filamentos", (tester) async {
    await _openCard(
      tester,
      _summary(
        waste: const InvestmentWaste(
          boughtG: 100,
          stockG: 90,
          soldG: 5,
          reason: "missing_adjustments",
          filamentsMissingAdjustment: 2,
        ),
      ),
    );
    expect(find.textContaining("falta acertar 2 filamentos"), findsOneWidget);
    expect(find.textContaining(" g ≈"), findsNothing);
  });

  testWidgets("filamentos vendidos sem compra lançada", (tester) async {
    await _openCard(
      tester,
      _summary(
        waste: const InvestmentWaste(
          boughtG: 100,
          stockG: 50,
          soldG: 30,
          grams: 20,
          euros: 1,
          filamentsSoldWithoutPurchase: 3,
        ),
      ),
    );
    expect(find.textContaining("3 filamentos vendidos sem compra lançada"), findsOneWidget);
  });

  testWidgets("custos fixos por confirmar: avisa ao lado do lucro", (tester) async {
    await _openCard(tester, _summary(unconfirmed: 2));
    expect(find.text("2 custos fixos por confirmar — o lucro pode estar alto"), findsOneWidget);
  });

  testWidgets("um custo fixo por confirmar: singular", (tester) async {
    await _openCard(tester, _summary(unconfirmed: 1));
    expect(find.text("1 custo fixo por confirmar — o lucro pode estar alto"), findsOneWidget);
  });

  testWidgets("sem custos por confirmar: sem aviso", (tester) async {
    await _openCard(tester, _summary());
    expect(find.textContaining("por confirmar"), findsNothing);
  });

  testWidgets("erro ao carregar: traço e tentar outra vez, nunca 0 €", (tester) async {
    await _openCard(tester, _summary(), fails: true);
    expect(find.text("—"), findsOneWidget);
    expect(find.text("Tentar outra vez"), findsOneWidget);
    expect(find.textContaining("0,00 €"), findsNothing);
  });

  group("no Dashboard", () {
    Future<void> openDashboard(WidgetTester tester, SessionNotifier Function() session) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(session),
            ordersProvider.overrideWith((ref) async => <Order>[]),
            fixedCostsProvider.overrideWith((ref) async => <FixedCost>[]),
            investmentSummaryProvider.overrideWith((ref) async => _summary()),
          ],
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets("o administrador vê o cartão", (tester) async {
      await openDashboard(tester, _Admin.new);
      expect(find.text("Investimento e retorno"), findsOneWidget);
    });

    testWidgets("o colaborador não vê o cartão", (tester) async {
      await openDashboard(tester, _Staff.new);
      expect(find.text("Investimento e retorno"), findsNothing);
    });
  });
}
