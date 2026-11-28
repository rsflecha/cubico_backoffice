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

/// Dois custos: um por confirmar (entrou em março de 2026) e um confirmado.
Future<void> _openCardWith(WidgetTester tester, List<FixedCost> costs) async {
  tester.view.physicalSize = const Size(1000, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demoModeProvider.overrideWith(_Demo.new),
        sessionProvider.overrideWith(_Admin.new),
        fixedCostsProvider.overrideWith((ref) async => costs),
      ],
      child: const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: FixedCostsCard()))),
    ),
  );
  await _settle(tester);
}

void main() {
  testWidgets("custo por confirmar: o mês de início abre vazio e «Guardar» exige-o", (tester) async {
    await _openCardWith(tester, [
      FixedCost(id: 1, name: "Pendente", monthlyValue: 10, startMonth: DateTime(2026, 3)),
    ]);
    await tester.tap(find.text("Pendente"));
    await _settle(tester);
    final start = tester.widget<TextField>(find.widgetWithText(TextField, "Mês de início"));
    expect(start.controller!.text, "");
    await tester.tap(find.text("Guardar"));
    await _settle(tester);
    expect(find.text("Falta o mês de início."), findsOneWidget);
    expect(find.text("Pendente"), findsWidgets); // a janela não fechou
  });

  testWidgets("custo confirmado: o mês de início vem preenchido", (tester) async {
    await _openCardWith(tester, [
      FixedCost(id: 1, name: "Certo", monthlyValue: 10, startMonth: DateTime(2026, 3), datesConfirmed: true),
    ]);
    await tester.tap(find.text("Certo"));
    await _settle(tester);
    final start = tester.widget<TextField>(find.widgetWithText(TextField, "Mês de início"));
    expect(start.controller!.text, "03/2026");
  });

  testWidgets("a lista marca os custos por confirmar", (tester) async {
    await _openCardWith(tester, [
      FixedCost(id: 1, name: "Pendente", monthlyValue: 10, startMonth: DateTime(2026, 3)),
      FixedCost(id: 2, name: "Certo", monthlyValue: 5, startMonth: DateTime(2026, 3), datesConfirmed: true),
    ]);
    expect(find.textContaining("por confirmar"), findsOneWidget);
  });

  testWidgets("o aviso diz o mês guardado, não o mês de hoje", (tester) async {
    await _openCardWith(tester, [
      FixedCost(id: 1, name: "Pendente", monthlyValue: 10, startMonth: DateTime(2026, 3)),
    ]);
    expect(find.textContaining("entraram como 03/2026"), findsOneWidget);
  });

  testWidgets("«Total por mês» só soma os custos ativos neste mês", (tester) async {
    final now = DateTime.now();
    await _openCardWith(tester, [
      FixedCost(
        id: 1,
        name: "Acabou",
        monthlyValue: 50,
        startMonth: DateTime(2025, 1),
        endMonth: DateTime(now.year, now.month - 1),
        datesConfirmed: true,
      ),
      FixedCost(id: 2, name: "Ativo", monthlyValue: 8, startMonth: DateTime(2025, 1), datesConfirmed: true),
    ]);
    expect(find.text("8,00 €"), findsNWidgets(2)); // a linha e o total
    expect(find.text("58,00 €"), findsNothing);
  });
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
