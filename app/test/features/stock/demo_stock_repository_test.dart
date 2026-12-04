import 'package:cubico_backoffice/features/costs/domain/filament.dart';
import 'package:cubico_backoffice/features/costs/data/demo_filament_repository.dart';
import 'package:cubico_backoffice/features/stock/data/demo_stock_repository.dart';
import 'package:cubico_backoffice/features/stock/domain/filament_movement.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  inactiveRule();
  reversalRule();
  DemoStockRepository make() => DemoStockRepository(DemoFilamentRepository());

  Future<double> stockOf(DemoStockRepository r, int id) async =>
      (await r.fetchStock()).firstWhere((s) => s.filamentId == id).stockG;

  test("começa vazio: só os filamentos com movimentos aparecem", () async {
    final r = make();
    expect(await r.fetchStock(), isEmpty);
    await r.addPurchase(1, spools: 1, paidPrice: 13.43, shippingShare: 0);
    expect(await stockOf(r, 1), 1000);
    expect((await r.fetchStock()).length, 1);
  });

  test("uma compra de 2 rolos sobe o stock 2000 g e aparece primeiro", () async {
    final r = make();
    await r.addPurchase(1, spools: 2, paidPrice: 20, shippingShare: 3);
    expect(await stockOf(r, 1), 2000);
    final moves = await r.fetchMovements(1);
    expect(moves.first.type, MovementType.purchase);
    expect(moves.first.grams, 2000);
  });

  test("a compra escreve o preço no filamento; editar a ficha não o muda", () async {
    final filaments = DemoFilamentRepository();
    final r = DemoStockRepository(filaments);
    await r.addPurchase(1, spools: 2, paidPrice: 20, shippingShare: 3);
    var f = (await filaments.fetchAll()).firstWhere((x) => x.id == 1);
    expect([f.paidPrice, f.shippingCost, f.spoolsInOrder], [20, 3, 2]);

    await filaments.update(f.copyWith(paidPrice: 1, shippingCost: 9, spoolsInOrder: 7, emptySpoolG: 200));
    f = (await filaments.fetchAll()).firstWhere((x) => x.id == 1);
    expect([f.paidPrice, f.shippingCost, f.spoolsInOrder, f.emptySpoolG], [20, 3, 2, 200]);
  });

  test("um gasto de 160,9 g baixa o stock e fica no histórico como falha, com a nota", () async {
    final r = make();
    await r.addPurchase(1, spools: 1, paidPrice: 20, shippingShare: 0);
    final m = await r.recordWaste(1, grams: 160.9, note: " Suporte para casa ");
    expect(m.type, MovementType.failure);
    expect(m.grams, -160.9);
    expect(m.note, "Suporte para casa");
    expect(await stockOf(r, 1), closeTo(839.1, 0.001));
    expect(() => r.recordWaste(1, grams: 900, note: "x"), throwsStateError, reason: "mais do que o stock");
  });

  test("um acerto com 1 rolo fechado deixa o stock em 1000 g", () async {
    final r = make();
    await r.addPurchase(1, spools: 2, paidPrice: 20, shippingShare: 3);
    final m = await r.recordAdjustment(1, closedSpools: 1, openGrossG: []);
    expect(m.type, MovementType.adjustment);
    expect(m.grams, -1000);
    expect(await stockOf(r, 1), 1000);
  });

  test("um acerto com rolo aberto usa a tara do filamento", () async {
    final r = make();
    await r.recordAdjustment(1, closedSpools: 0, openGrossG: [712]);
    expect(await stockOf(r, 1), 462);
  });

  test("FilamentMovement.fromJson sem paid_price dá null", () {
    final m = FilamentMovement.fromJson({
      "id": 5,
      "filament_id": 1,
      "movement_type": "consumption",
      "grams": -12.5,
      "spools": null,
      "print_job_id": 3,
      "note": null,
      "user_name": "Ana",
      "created_at": "2026-11-27 10:30:00",
    });
    expect(m.paidPrice, isNull);
    expect(m.shippingCost, isNull);
    expect(m.type, MovementType.consumption);
    expect(m.grams, -12.5);
  });
}

/// Um repositório de filamentos com um inativo, para a regra "só os ativos têm linha de stock".
class _WithInactive extends DemoFilamentRepository {
  @override
  Future<List<Filament>> fetchAll() async {
    final all = await super.fetchAll();
    return [for (final f in all) f.id == 2 ? f.copyWith(isActive: false) : f];
  }
}

void inactiveRule() {
  test("filamento inativo não tem linha de stock (como na API)", () async {
    final r = DemoStockRepository(_WithInactive());
    for (final id in [1, 2, 3]) {
      await r.addPurchase(id, spools: 1, paidPrice: 10, shippingShare: 0);
    }
    final ids = (await r.fetchStock()).map((s) => s.filamentId).toList();
    expect(ids, [1, 3]);
  });
}

void reversalRule() {
  test("estornar o movimento de uma compra devolve o stock", () async {
    final r = DemoStockRepository(DemoFilamentRepository());
    final m = await r.addPurchase(1, spools: 2, paidPrice: 20, shippingShare: 0);
    r.reverseMovement(1, m.id);
    expect((await r.fetchStock()).single.stockG, 0);
    expect((await r.fetchMovements(1)).first.type, MovementType.reversal);
  });
}
