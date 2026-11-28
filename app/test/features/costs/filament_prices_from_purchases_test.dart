import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/costs/domain/filament.dart';
import 'package:cubico_backoffice/features/costs/domain/filament_repository.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/costs/presentation/tabs/filaments_tab.dart';
import 'package:cubico_backoffice/features/purchases/domain/last_purchase.dart';
import 'package:cubico_backoffice/features/purchases/domain/supplier_purchase.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// O preço pago, os portes e os rolos da encomenda vêm só das compras a fornecedores:
/// a ficha do filamento não os deixa mudar, e a tabela diz de que compra vêm.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

class _Repo implements FilamentRepository {
  _Repo(this.items);
  List<Filament> items;
  Filament? created;

  @override
  Future<List<Filament>> fetchAll() async => List.of(items);

  @override
  Future<Filament> create(Filament draft) async {
    created = draft;
    items = [...items, draft.copyWith(id: 99)];
    return draft;
  }

  @override
  Future<Filament> update(Filament f) async {
    items = [for (final x in items) x.id == f.id ? f : x];
    return f;
  }
}

/// Filamento 1 com compra; filamento 2 sem compras.
final _items = [
  const Filament(
    id: 1,
    material: "PLA",
    colorName: "Preto",
    listPrice: 20,
    paidPrice: 14,
    shippingCost: 6,
    spoolsInOrder: 3,
  ),
  const Filament(id: 2, material: "PETG", colorName: "Branco", listPrice: 18, paidPrice: 18),
];

SupplierPurchase _purchase(int id, DateTime date, List<int> filamentIds) => SupplierPurchase(
  id: id,
  supplier: "Bambu",
  purchaseDate: date,
  shippingCost: 0,
  total: 0,
  lines: [
    for (final f in filamentIds)
      SupplierPurchaseLine(kind: PurchaseLineKind.filament, filamentId: f, quantity: 1, unitPrice: 10),
  ],
);

Future<_Repo> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = _Repo(List.of(_items));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demoModeProvider.overrideWith(_Demo.new),
        filamentRepositoryProvider.overrideWithValue(repo),
        supplierPurchasesProvider.overrideWith(
          (ref) async => [
            _purchase(1, DateTime(2026, 10, 2), [1]),
            _purchase(2, DateTime(2026, 11, 20), [1]),
          ],
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: FilamentsTab())),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Finder _field(String label) =>
    find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == label);

/// Passos curtos em vez de pumpAndSettle: o spinner de "a guardar" nunca assenta.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  test("última compra de cada filamento: a de data mais recente", () {
    final dates = lastPurchaseDates([
      _purchase(1, DateTime(2026, 11, 20), [1]),
      _purchase(2, DateTime(2026, 10, 2), [1, 2]), // lançada depois, mas mais antiga
    ]);
    expect(dates, {1: DateTime(2026, 11, 20), 2: DateTime(2026, 10, 2)});
  });

  testWidgets("a ficha não tem preço pago, portes nem rolos da compra", (tester) async {
    await _open(tester);
    await tester.tap(find.text("Preto"));
    await tester.pumpAndSettle();

    expect(_field("Preço normal"), findsOneWidget);
    expect(_field("Preço pago"), findsNothing);
    expect(_field("Portes da compra"), findsNothing);
    expect(_field("Rolos nessa compra"), findsNothing);
  });

  testWidgets("editar a ficha não mexe nos valores da compra", (tester) async {
    final repo = await _open(tester);
    await tester.tap(find.text("Preto"));
    await tester.pumpAndSettle();
    await tester.enterText(_field("Preço normal"), "25");
    await tester.pump();
    await tester.tap(find.text("Guardar"));
    await _settle(tester);

    final saved = repo.items.firstWhere((f) => f.id == 1);
    expect(saved.listPrice, 25);
    expect(saved.paidPrice, 14);
    expect(saved.shippingCost, 6);
    expect(saved.spoolsInOrder, 3);
  });

  testWidgets("filamento novo conta pelo preço normal, sem portes", (tester) async {
    final repo = await _open(tester);
    await tester.tap(find.text("Adicionar filamento"));
    await tester.pumpAndSettle();
    await tester.enterText(_field("Tipo"), "PLA");
    await tester.enterText(_field("Cor"), "Verde");
    await tester.enterText(_field("Preço normal"), "19,99");
    await tester.pump();
    await tester.tap(find.text("Adicionar à lista"));
    await _settle(tester);

    expect(repo.created, isNotNull);
    expect(repo.created!.paidPrice, 19.99);
    expect(repo.created!.shippingCost, 0);
    expect(repo.created!.spoolsInOrder, 1);
  });

  testWidgets("a tabela diz de que compra vem o preço", (tester) async {
    await _open(tester);

    expect(find.text("compra de 20/11/2026"), findsOneWidget);
    expect(find.text("sem compras"), findsOneWidget);
  });
}
