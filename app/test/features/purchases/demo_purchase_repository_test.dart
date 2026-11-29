import 'package:cubico_backoffice/features/costs/data/demo_filament_repository.dart';
import 'package:cubico_backoffice/features/costs/data/demo_fixed_cost_repository.dart';
import 'package:cubico_backoffice/features/orders/data/demo_order_repository.dart';
import 'package:cubico_backoffice/features/purchases/data/demo_purchase_repository.dart';
import 'package:cubico_backoffice/features/purchases/domain/supplier_purchase.dart';
import 'package:cubico_backoffice/features/stock/data/demo_stock_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DemoStockRepository stock;
  late DemoPurchaseRepository repo;

  setUp(() {
    stock = DemoStockRepository(DemoFilamentRepository());
    repo = DemoPurchaseRepository(stock: stock, orders: DemoOrderRepository(), fixedCosts: DemoFixedCostRepository());
  });

  Future<double> stockOf(int id) async => (await stock.fetchStock()).firstWhere((s) => s.filamentId == id).stockG;

  SupplierPurchase draft({int rolls = 2}) => SupplierPurchase(
        id: 0,
        supplier: "Bambu Lab Store",
        purchaseDate: DateTime(2026, 11, 20),
        shippingCost: 5,
        total: 0,
        lines: [
          SupplierPurchaseLine(kind: PurchaseLineKind.filament, filamentId: 1, quantity: rolls, unitPrice: 15),
          const SupplierPurchaseLine(kind: PurchaseLineKind.other, description: "Fita", quantity: 1, unitPrice: 3),
        ],
      );

  test("há 3 compras de exemplo e o stock delas já lá está", () async {
    final all = await repo.fetchPurchases();
    expect(all.length, 3);
    expect(await stockOf(1), 1000);
  });

  test("criar uma compra com 2 rolos sobe o stock 2 × peso do rolo; apagar volta", () async {
    await repo.fetchPurchases();
    final before = await stockOf(1);
    final created = await repo.createPurchase(draft());
    expect(created.total, 38); // 2 × 15 + 1 × 3 + 5 de portes
    expect(await stockOf(1), before + 2000);
    await repo.deletePurchase(created.id);
    expect(await stockOf(1), before);
  });

  test("editar a compra ajusta o stock (2 rolos passam a 3)", () async {
    await repo.fetchPurchases();
    final before = await stockOf(1);
    final created = await repo.createPurchase(draft());
    await repo.updatePurchase(draft(rolls: 3).copyWith(id: created.id));
    expect(await stockOf(1), before + 3000);
  });

  test("o investido sobe e desce o total da compra", () async {
    final before = (await repo.fetchInvestmentSummary()).invested.total;
    final created = await repo.createPurchase(draft());
    expect((await repo.fetchInvestmentSummary()).invested.total, closeTo(before + 38, 0.001));
    await repo.deletePurchase(created.id);
    expect((await repo.fetchInvestmentSummary()).invested.total, closeTo(before, 0.001));
  });

  test("desconto: baixa o total e o investido, não o filamento nem o preço do rolo", () async {
    final before = (await repo.fetchInvestmentSummary()).invested;
    final created = await repo.createPurchase(draft().copyWith(discount: 4));
    // 2 × 15 + 3 + 5 de portes − 4 = 34
    expect(created.total, closeTo(34, 0.001));
    expect(created.discount, 4);
    expect(created.lines.first.unitPrice, 15);
    final after = (await repo.fetchInvestmentSummary()).invested;
    expect(after.total, closeTo(before.total + 34, 0.001));
    expect(after.discount, closeTo(before.discount + 4, 0.001));
    expect(after.filament - before.filament, closeTo(30 + created.lines.first.shippingShare, 0.001));
  });

  test("desconto maior que o total: recusa", () async {
    expect(() => repo.createPurchase(draft().copyWith(discount: 38.01)), throwsStateError);
  });

  test("o resumo: lucro = lucro das encomendas - custos fixos", () async {
    final s = await repo.fetchInvestmentSummary();
    expect(s.profit, closeTo(s.ordersProfit - s.fixedCosts, 0.01));
    expect(s.invested.total, greaterThan(0));
  });
}
