import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_tab.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// O separador «Compras a fornecedores» em modo demo: lista, registar, validar e editar.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui", email: "rui@teste.pt", role: UserRole.admin);
}

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demoModeProvider.overrideWith(_Demo.new),
        sessionProvider.overrideWith(_Admin.new),
      ],
      child: const MaterialApp(home: Scaffold(body: PurchasesTab())),
    ),
  );
  await _settle(tester);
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
  phoneTests();
  testWidgets("a janela da compra não fecha ao tocar fora (podia perder o refresh e lançar a compra duas vezes)", (tester) async {
    await _open(tester);
    await tester.tap(find.text("Registar compra"));
    await _settle(tester);
    expect(find.text("Gravar"), findsOneWidget);
    await tester.tapAt(const Offset(5, 5)); // fora da janela
    await _settle(tester);
    expect(find.text("Gravar"), findsOneWidget);
  });

  testWidgets("lista: as 3 compras do demo com o total de cada uma", (tester) async {
    await _open(tester);
    expect(find.text("Bambu Lab Store"), findsNWidgets(3));
    expect(find.text("11,88 €"), findsOneWidget);
    expect(find.text("399,00 €"), findsOneWidget);
    expect(find.text("37,21 €"), findsOneWidget);
    expect(find.textContaining("10/11/2026"), findsOneWidget);
    expect(find.textContaining("3 linhas"), findsOneWidget);
    expect(find.text("Registar compra"), findsOneWidget);
  });

  testWidgets("registar uma compra com 1 linha de filamento: 2 rolos × 20 € + 5 de portes = 45,00 €", (tester) async {
    await _open(tester);
    await tester.tap(find.text("Registar compra"));
    await _settle(tester);
    await _type(tester, "Fornecedor", "Bambu Lab Store");
    await tester.tap(find.byKey(const ValueKey("line-0-filament")));
    await _settle(tester);
    await tester.tap(find.text("PLA Black Basic · Bambu Lab").last);
    await _settle(tester);
    await _type(tester, "Rolos", "2");
    await _type(tester, "Preço por rolo", "20");
    await _type(tester, "Portes", "5");
    expect(find.text("Total: 45,00 €"), findsOneWidget);
    await tester.tap(find.text("Gravar"));
    await _settle(tester);
    expect(find.text("45,00 €"), findsOneWidget);
    expect(find.text("Bambu Lab Store"), findsNWidgets(4));
  });

  testWidgets("desconto: 2 × 20 € + 5 de portes − 7,50 de desconto = 37,50 €", (tester) async {
    await _open(tester);
    await tester.tap(find.text("Registar compra"));
    await _settle(tester);
    await _type(tester, "Fornecedor", "Loja com desconto");
    await tester.tap(find.byKey(const ValueKey("line-0-filament")));
    await _settle(tester);
    await tester.tap(find.text("PLA Black Basic · Bambu Lab").last);
    await _settle(tester);
    await _type(tester, "Rolos", "2");
    await _type(tester, "Preço por rolo", "20");
    await _type(tester, "Portes", "5");
    await _type(tester, "Desconto", "7,50");
    expect(find.text("Total: 37,50 €"), findsOneWidget);
    await tester.tap(find.text("Gravar"));
    await _settle(tester);
    expect(find.text("37,50 €"), findsOneWidget);
  });

  testWidgets("desconto maior que o total: erro e não grava", (tester) async {
    await _open(tester);
    await tester.tap(find.text("Registar compra"));
    await _settle(tester);
    await _type(tester, "Fornecedor", "Loja com desconto");
    await tester.tap(find.byKey(const ValueKey("line-0-filament")));
    await _settle(tester);
    await tester.tap(find.text("PLA Black Basic · Bambu Lab").last);
    await _settle(tester);
    await _type(tester, "Rolos", "1");
    await _type(tester, "Preço por rolo", "10");
    await _type(tester, "Desconto", "11");
    await tester.tap(find.text("Gravar"));
    await _settle(tester);
    expect(find.text("O desconto não pode ser maior que o total da compra."), findsOneWidget);
  });

  testWidgets("preço 0: mostra o erro da API e não grava", (tester) async {
    await _open(tester);
    await tester.tap(find.text("Registar compra"));
    await _settle(tester);
    await _type(tester, "Fornecedor", "Outro");
    await tester.tap(find.byKey(const ValueKey("line-0-filament")));
    await _settle(tester);
    await tester.tap(find.text("PLA Black Basic · Bambu Lab").last);
    await _settle(tester);
    await _type(tester, "Rolos", "1");
    await _type(tester, "Preço por rolo", "0");
    await tester.tap(find.text("Gravar"));
    await _settle(tester);
    expect(find.text("O preço tem de ser maior que zero."), findsOneWidget);
    // o diálogo continua aberto e a lista não ganhou nada
    expect(find.text("Cancelar"), findsOneWidget);
    await tester.tap(find.text("Cancelar"));
    await _settle(tester);
    expect(find.text("Outro"), findsNothing);
  });

  testWidgets("editar e mudar os rolos: avisa que o stock muda antes de gravar", (tester) async {
    await _open(tester);
    await tester.tap(find.text("11,88 €"));
    await _settle(tester);
    expect(find.text("Apagar compra"), findsOneWidget);
    await _type(tester, "Rolos", "2");
    await tester.tap(find.text("Gravar"));
    await _settle(tester);
    expect(find.textContaining("O stock de"), findsOneWidget);
    expect(find.textContaining("muda +1000 g"), findsOneWidget);
    expect(find.textContaining("faz um acerto novo"), findsOneWidget);
    await tester.tap(find.text("Continuar"));
    await _settle(tester);
    expect(find.text("Apagar compra"), findsNothing);
    expect(find.text("23,76 €"), findsOneWidget);
  });

  testWidgets("editar sem mexer nas gramas: grava sem aviso", (tester) async {
    await _open(tester);
    await tester.tap(find.text("399,00 €"));
    await _settle(tester);
    await _type(tester, "Nota", "Com fatura");
    await tester.tap(find.text("Gravar"));
    await _settle(tester);
    expect(find.textContaining("O stock de"), findsNothing);
    expect(find.text("Apagar compra"), findsNothing);
  });

  testWidgets("apagar: pede confirmação, avisa do stock e tira a compra da lista", (tester) async {
    await _open(tester);
    await tester.tap(find.text("11,88 €"));
    await _settle(tester);
    await tester.tap(find.text("Apagar compra"));
    await _settle(tester);
    expect(find.textContaining("O stock de"), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, "Apagar"));
    await _settle(tester);
    expect(find.text("11,88 €"), findsNothing);
    expect(find.text("Bambu Lab Store"), findsNWidgets(2));
  });
}

void _narrow(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
}

void phoneTests() {
  testWidgets("telemóvel pequeno (320 px): lista e formulário sem transbordar, nos 3 tipos de linha", (tester) async {
    await _open(tester);
    _narrow(tester);
    await tester.pump();
    await tester.tap(find.text("Registar compra"));
    await _settle(tester);
    for (final kind in ["Embalagem ou componente", "Equipamento ou outro"]) {
      await tester.tap(find.text("Tipo").first);
      await _settle(tester);
      await tester.tap(find.text(kind).last);
      await _settle(tester);
    }
    await tester.ensureVisible(find.text("Adicionar linha"));
    await tester.pump();
    await tester.tap(find.text("Adicionar linha"));
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });
}
