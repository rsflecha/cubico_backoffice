import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/costs/domain/fixed_cost.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/costs/presentation/widgets/fixed_costs_card.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/dashboard_screen.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/purchases/domain/investment_summary.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Custos fixos com mês de início e fim: o aviso, a janela e o Dashboard do mês.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui", email: "rui@teste.pt", role: UserRole.admin);
}

const _warning = "Confirma o mês de início de cada custo fixo";

/// A demo tem 300 ms de latência por pedido: deixa passar o tempo.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _openCard(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1000, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demoModeProvider.overrideWith(_Demo.new),
        sessionProvider.overrideWith(_Admin.new),
      ],
      child: const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: FixedCostsCard()))),
    ),
  );
  await _settle(tester);
}

void main() {
  testWidgets("custo por confirmar: aviso; depois de gravar com um mês, o aviso sai", (tester) async {
    await _openCard(tester);
    expect(find.textContaining(_warning), findsOneWidget);
    expect(find.textContaining("Sem isto o retorno no Dashboard fica errado."), findsOneWidget);

    await tester.tap(find.text("Claude Pro"));
    await _settle(tester);
    expect(find.widgetWithText(TextField, "Mês de início"), findsOneWidget);
    expect(find.widgetWithText(TextField, "Mês de fim (se foi cancelado)"), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, "Mês de início"), "01/2026");
    await tester.tap(find.text("Guardar"));
    await _settle(tester);

    expect(find.textContaining(_warning), findsNothing);
  });

  testWidgets("o fim antes do início é recusado", (tester) async {
    await _openCard(tester);
    await tester.tap(find.text("Claude Pro"));
    await _settle(tester);
    await tester.enterText(find.widgetWithText(TextField, "Mês de início"), "06/2026");
    await tester.enterText(find.widgetWithText(TextField, "Mês de fim (se foi cancelado)"), "05/2026");
    await tester.tap(find.text("Guardar"));
    await _settle(tester);
    expect(find.text("O mês de fim não pode ser antes do mês de início."), findsOneWidget);
  });

  testWidgets("o Dashboard só tira os custos fixos ativos neste mês", (tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith(_Admin.new),
          ordersProvider.overrideWith((ref) async => <Order>[]),
          fixedCostsProvider.overrideWith(
            (ref) async => [
              // acabou no mês passado: não conta
              FixedCost(
                id: 1,
                name: "Antigo",
                monthlyValue: 50,
                startMonth: DateTime(2025, 1),
                endMonth: lastMonth,
                datesConfirmed: true,
              ),
              FixedCost(id: 2, name: "Atual", monthlyValue: 8, startMonth: DateTime(2025, 1), datesConfirmed: true),
            ],
          ),
          investmentSummaryProvider.overrideWith(
            (ref) async => const InvestmentSummary(
              invested: InvestedBreakdown(total: 0, filament: 0, component: 0, other: 0),
              sales: 0,
              ordersProfit: 0,
              fixedCosts: 0,
              profit: 0,
              recoveredPct: 0,
              waste: InvestmentWaste(boughtG: 0, stockG: 0, soldG: 0, grams: 0, euros: 0),
            ),
          ),
        ],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("8,00 €"), findsOneWidget); // custos fixos do mês: só o ativo
    expect(find.text("58,00 €"), findsNothing);
    expect(find.text("-8,00 €"), findsOneWidget); // lucro depois dos fixos
  });
}
