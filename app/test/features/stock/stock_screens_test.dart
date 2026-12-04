import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/costs/domain/filament.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/stock/domain/filament_stock.dart';
import 'package:cubico_backoffice/features/stock/presentation/filament_stock_screen.dart';
import 'package:cubico_backoffice/features/stock/presentation/stock_providers.dart';
import 'package:cubico_backoffice/features/stock/presentation/stock_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Os ecrãs do Stock em modo demo: lista, histórico e acerto pesando.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui", email: "rui@teste.pt", role: UserRole.admin);
}

class _Staff extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 2, name: "Sara", email: "sara@teste.pt", role: UserRole.staff);
}

/// Abre [home] com o utilizador pedido; devolve o container para espreitar o estado.
Future<ProviderContainer> _open(WidgetTester tester, Widget home, {bool admin = true, List<Override> extra = const []}) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demoModeProvider.overrideWith(_Demo.new),
        sessionProvider.overrideWith(admin ? _Admin.new : _Staff.new),
        ...extra,
      ],
      child: MaterialApp(home: home),
    ),
  );
  await _settle(tester);
  return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}

/// Passos curtos em vez de pumpAndSettle: o spinner de "a gravar" nunca assenta.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Finder _field(String label) => find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == label);

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.enterText(_field(label), text);
  await tester.pump();
}

void main() {
  fixRound1();
  testWidgets("lista: cada filamento com rolos e gramas (do stock de exemplo das compras)", (tester) async {
    await _open(tester, const StockScreen());
    expect(find.text("PLA Black Basic · Bambu Lab"), findsOneWidget);
    expect(find.text("PETG Translucent · Bambu Lab"), findsOneWidget);
    expect(find.text("PLA Orange Basic · Bambu Lab"), findsOneWidget);
    expect(find.textContaining("1,0 rolos"), findsNWidgets(3));
    expect(find.textContaining("1000 g"), findsNWidgets(3));
  });

  testWidgets("lista: o colaborador também vê o stock", (tester) async {
    await _open(tester, const StockScreen(), admin: false);
    expect(find.text("PLA Black Basic · Bambu Lab"), findsOneWidget);
    expect(find.textContaining("1000 g"), findsNWidgets(3));
  });

  testWidgets("histórico: o colaborador não vê «Acertar» nem nenhum €", (tester) async {
    await _open(tester, const FilamentStockScreen(filamentId: 1), admin: false);
    expect(find.textContaining("Compra"), findsOneWidget); // o histórico carregou
    expect(find.text("Acertar"), findsNothing);
    expect(find.textContaining("€"), findsNothing);
  });

  testWidgets("histórico: o administrador vê «Acertar» e o preço por rolo", (tester) async {
    await _open(tester, const FilamentStockScreen(filamentId: 1));
    expect(find.text("Acertar"), findsOneWidget);
    expect(find.textContaining("€/rolo"), findsOneWidget);
  });

  testWidgets("acerto com a tara: mostra o total real e a diferença", (tester) async {
    await _open(tester, const FilamentStockScreen(filamentId: 1));
    await tester.tap(find.text("Acertar"));
    await _settle(tester);
    await _type(tester, "Rolos fechados", "2");
    await _type(tester, "Rolo aberto 1 (peso na balança, g)", "712");
    expect(find.text("Total real: 2462 g"), findsOneWidget);
    expect(find.text("Diferença: +1462 g"), findsOneWidget);
  });

  testWidgets("acerto: rolo aberto mais leve que o carretel não se grava", (tester) async {
    await _open(tester, const FilamentStockScreen(filamentId: 1));
    await tester.tap(find.text("Acertar"));
    await _settle(tester);
    await _type(tester, "Rolo aberto 1 (peso na balança, g)", "240");
    expect(find.textContaining("não pode pesar menos do que o carretel"), findsOneWidget);
    final save = tester.widget<FilledButton>(find.widgetWithText(FilledButton, "Gravar"));
    expect(save.onPressed, isNull);
  });

  testWidgets("acerto sem tara: não há linhas de rolo aberto e diz onde preencher", (tester) async {
    await _open(tester, const FilamentStockScreen(filamentId: 2));
    await tester.tap(find.text("Acertar"));
    await _settle(tester);
    expect(_field("Rolo aberto 1 (peso na balança, g)"), findsNothing);
    expect(find.textContaining("Custos e preços"), findsOneWidget);
  });

  testWidgets("acerto gravado entra no histórico", (tester) async {
    final container = await _open(tester, const FilamentStockScreen(filamentId: 1));
    await tester.tap(find.text("Acertar"));
    await _settle(tester);
    await _type(tester, "Rolos fechados", "2");
    await _type(tester, "Rolo aberto 1 (peso na balança, g)", "712");
    await tester.tap(find.text("Gravar"));
    await _settle(tester);
    final movements = (await tester.runAsync(() => container.read(stockRepositoryProvider).fetchMovements(1)))!;
    expect(movements.length, 2);
    expect(movements.first.grams, 1462);
    expect(find.text("Acerto (pesado)"), findsOneWidget);
  });

  testWidgets("gasto: o colaborador não vê «Registar gasto»", (tester) async {
    await _open(tester, const FilamentStockScreen(filamentId: 1), admin: false);
    expect(find.textContaining("Compra"), findsOneWidget); // o histórico carregou
    expect(find.text("Registar gasto"), findsNothing);
  });

  testWidgets("gasto gravado baixa o stock e entra no histórico com a nota", (tester) async {
    final container = await _open(tester, const FilamentStockScreen(filamentId: 1));
    await tester.tap(find.text("Registar gasto"));
    await _settle(tester);
    await _type(tester, "Gramas gastas", "160,9");
    await _type(tester, "Para que foi", "Suporte para casa");
    expect(find.text("Fica em stock: 839,1 g"), findsOneWidget);
    await tester.tap(find.text("Gravar"));
    await _settle(tester);
    final movements = (await tester.runAsync(() => container.read(stockRepositoryProvider).fetchMovements(1)))!;
    expect(movements.first.grams, -160.9);
    expect(find.text("Gasto (fora das encomendas)"), findsOneWidget);
    expect(find.textContaining("Suporte para casa"), findsOneWidget);
    expect(find.text("−160,9 g"), findsOneWidget);
    expect(find.text("839,1 g em stock"), findsOneWidget);
  });

  testWidgets("gasto: mais do que o stock ou sem nota não se grava", (tester) async {
    await _open(tester, const FilamentStockScreen(filamentId: 1));
    await tester.tap(find.text("Registar gasto"));
    await _settle(tester);
    await _type(tester, "Gramas gastas", "1500");
    await _type(tester, "Para que foi", "x");
    expect(find.textContaining("Só há 1000 g em stock"), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, "Gravar")).onPressed, isNull);
    await _type(tester, "Gramas gastas", "10");
    await _type(tester, "Para que foi", "");
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, "Gravar")).onPressed, isNull);
  });
}

/// Fix round 1: erros de carregamento e lista de filamentos vazia.
void fixRound1() {
  testWidgets("histórico: filamentos que falham mostram erro com «Tentar outra vez»", (tester) async {
    await _open(
      tester,
      const FilamentStockScreen(filamentId: 1),
      extra: [filamentsProvider.overrideWith((ref) async => throw Exception("sem rede"))],
    );
    expect(find.textContaining("Não foi possível carregar o stock"), findsOneWidget);
    expect(find.text("Tentar outra vez"), findsOneWidget);
  });

  testWidgets("histórico: stock que falha mostra erro com «Tentar outra vez»", (tester) async {
    await _open(
      tester,
      const FilamentStockScreen(filamentId: 1),
      extra: [filamentStockProvider.overrideWith((ref) async => throw Exception("sem rede"))],
    );
    expect(find.textContaining("Não foi possível carregar o stock"), findsOneWidget);
    expect(find.text("Tentar outra vez"), findsOneWidget);
  });

  testWidgets("lista sem filamentos: mostra «Ainda não há filamentos.» e não rebenta", (tester) async {
    await _open(
      tester,
      const StockScreen(),
      extra: [filamentsProvider.overrideWith((ref) async => <Filament>[])],
    );
    expect(find.text("Ainda não há filamentos."), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("lista sem stock: sem «Registar compra»; o texto manda lançar as compras em Custos e preços", (tester) async {
    await _open(
      tester,
      const StockScreen(),
      extra: [filamentStockProvider.overrideWith((ref) async => <FilamentStock>[])],
    );
    expect(find.text("Registar compra"), findsNothing);
    expect(
      find.text(
        "Ainda não há filamento no stock. Lança as compras em Custos e preços → Compras a fornecedores "
        "(também as antigas) e depois faz o acerto na balança.",
      ),
      findsOneWidget,
    );
  });
}
