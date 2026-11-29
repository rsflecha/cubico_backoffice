import 'package:cubico_backoffice/features/costs/domain/fixed_cost_repository.dart';
import 'package:cubico_backoffice/features/orders/domain/order_repository.dart';
import 'package:cubico_backoffice/features/purchases/domain/investment_summary.dart';
import 'package:cubico_backoffice/features/purchases/domain/purchase_repository.dart';
import 'package:cubico_backoffice/features/purchases/domain/supplier_purchase.dart';
import 'package:cubico_backoffice/features/stock/data/demo_stock_repository.dart';

/// As compras a fornecedores em memória, para o modo demo (sem servidor).
/// Cada linha de filamento mete os rolos no stock do demo; editar ou apagar desfaz-os.
/// O resumo usa as compras do demo, as encomendas do demo e os custos fixos do demo.
class DemoPurchaseRepository implements PurchaseRepository {
  DemoPurchaseRepository({
    required this.stock,
    required this.orders,
    required this.fixedCosts,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final DemoStockRepository stock;
  final OrderRepository orders;
  final FixedCostRepository fixedCosts;
  final DateTime Function() _now;

  final List<SupplierPurchase> _items = [];
  // o movimento de stock de cada linha de filamento: lineId -> (filamentId, movementId)
  final Map<int, (int, int)> _movementOfLine = {};
  int _nextId = 1;
  int _nextLineId = 1;
  Future<void>? _seeded;

  Future<void> _latency() => Future.delayed(const Duration(milliseconds: 300));

  /// As 3 compras de exemplo, da mais antiga para a mais recente (os movimentos nascem por ordem).
  Future<void> _seed() async {
    await _add(
      SupplierPurchase(
        id: 0,
        supplier: "Bambu Lab Store",
        purchaseDate: DateTime(2025, 12, 15),
        shippingCost: 0,
        total: 0,
        lines: const [
          SupplierPurchaseLine(kind: PurchaseLineKind.filament, filamentId: 3, quantity: 1, unitPrice: 11.88),
        ],
      ),
    );
    await _add(
      SupplierPurchase(
        id: 0,
        supplier: "Bambu Lab Store",
        purchaseDate: DateTime(2026, 10, 2),
        shippingCost: 0,
        note: "A impressora",
        total: 0,
        lines: const [
          SupplierPurchaseLine(
            kind: PurchaseLineKind.other,
            description: "Impressora Bambu Lab A1",
            quantity: 1,
            unitPrice: 399,
          ),
        ],
      ),
    );
    await _add(
      SupplierPurchase(
        id: 0,
        supplier: "Bambu Lab Store",
        purchaseDate: DateTime(2026, 11, 10),
        shippingCost: 4.9,
        total: 0,
        lines: const [
          SupplierPurchaseLine(kind: PurchaseLineKind.filament, filamentId: 1, quantity: 1, unitPrice: 13.43),
          SupplierPurchaseLine(kind: PurchaseLineKind.filament, filamentId: 2, quantity: 1, unitPrice: 11.88),
          SupplierPurchaseLine(
            kind: PurchaseLineKind.other,
            description: "Caixas de embalagem",
            quantity: 20,
            unitPrice: 0.35,
          ),
        ],
      ),
    );
  }

  /// Garante os exemplos antes de qualquer leitura ou escrita.
  Future<void> _ready() => _seeded ??= _seed();

  /// Os portes repartidos pelas linhas, ao valor de cada uma; a última leva a diferença dos arredondamentos.
  List<double> _shares(SupplierPurchase p) {
    final values = [for (final l in p.lines) l.value];
    final sum = values.fold<double>(0, (a, b) => a + b);
    final shares = <double>[];
    var given = 0.0;
    for (var i = 0; i < values.length; i++) {
      final share = i == values.length - 1
          ? p.shippingCost - given
          : (sum > 0 ? (p.shippingCost * values[i] / sum * 100).round() / 100 : 0.0);
      shares.add(share);
      given += share;
    }
    return shares;
  }

  void _validate(SupplierPurchase p) {
    if (p.supplier.trim().isEmpty) throw StateError("Falta o fornecedor.");
    if (p.lines.isEmpty) throw StateError("A compra precisa de pelo menos uma linha.");
    for (final l in p.lines) {
      if (l.quantity < 1) throw StateError("A quantidade tem de ser pelo menos 1.");
      if (l.unitPrice <= 0) throw StateError("O preço tem de ser maior que zero.");
      if (l.kind == PurchaseLineKind.filament && l.filamentId == null) throw StateError("Falta o filamento.");
      if (l.kind == PurchaseLineKind.other && (l.description ?? "").trim().isEmpty) {
        throw StateError("A linha \"outro\" precisa de uma descrição.");
      }
    }
    if (p.discount < 0) throw StateError("O desconto não pode ser negativo.");
    final gross = p.lines.fold<double>(p.shippingCost, (sum, l) => sum + l.value);
    if ((p.discount * 100).round() > (gross * 100).round()) {
      throw StateError("O desconto não pode ser maior que o total da compra.");
    }
  }

  /// Grava a compra (com ids novos) e mete os rolos no stock.
  Future<SupplierPurchase> _add(SupplierPurchase draft, {int? keepId}) async {
    _validate(draft);
    final id = keepId ?? _nextId++;
    final shares = _shares(draft);
    final lines = <SupplierPurchaseLine>[];
    for (var i = 0; i < draft.lines.length; i++) {
      final lineId = _nextLineId++;
      final line = draft.lines[i].copyWith(id: lineId, shippingShare: shares[i]);
      if (line.kind == PurchaseLineKind.filament) {
        final movement = await stock.addPurchase(
          line.filamentId!,
          spools: line.quantity,
          paidPrice: line.unitPrice,
          shippingShare: shares[i],
        );
        _movementOfLine[lineId] = (line.filamentId!, movement.id);
      }
      lines.add(line);
    }
    final total = lines.fold<double>(draft.shippingCost - draft.discount, (sum, l) => sum + l.value);
    final saved = draft.copyWith(
      id: id,
      total: (total * 100).round() / 100,
      lines: lines,
    );
    _items.add(saved);
    return saved;
  }

  /// Tira a compra da lista e desfaz o stock das suas linhas.
  void _remove(int id) {
    final index = _items.indexWhere((p) => p.id == id);
    if (index == -1) throw StateError("Essa compra não existe.");
    for (final line in _items[index].lines) {
      final ref = _movementOfLine.remove(line.id);
      if (ref != null) stock.reverseMovement(ref.$1, ref.$2);
    }
    _items.removeAt(index);
  }

  @override
  Future<List<SupplierPurchase>> fetchPurchases() async {
    await _latency();
    await _ready();
    final list = List<SupplierPurchase>.of(_items);
    list.sort((a, b) {
      final byDate = b.purchaseDate.compareTo(a.purchaseDate);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
    return list;
  }

  @override
  Future<SupplierPurchase> createPurchase(SupplierPurchase draft) async {
    await _latency();
    await _ready();
    return _add(draft);
  }

  @override
  Future<SupplierPurchase> updatePurchase(SupplierPurchase draft) async {
    await _latency();
    await _ready();
    _validate(draft);
    _remove(draft.id);
    return _add(draft, keepId: draft.id);
  }

  @override
  Future<void> deletePurchase(int id) async {
    await _latency();
    await _ready();
    _remove(id);
  }

  /// Quantos meses (inclusive) se pagou um custo fixo entre [from] e [to] (primeiros dias de mês).
  static int _monthsBetween(DateTime from, DateTime to) =>
      ((to.year - from.year) * 12 + to.month - from.month + 1).clamp(0, 1 << 30);

  static double _round(double v, int places) {
    final f = places == 1 ? 10 : 100;
    return (v * f).round() / f;
  }

  @override
  Future<InvestmentSummary> fetchInvestmentSummary() async {
    await _latency();
    await _ready();

    var filament = 0.0, component = 0.0, other = 0.0;
    var boughtG = 0.0;
    var discount = 0.0;
    for (final p in _items) {
      discount += p.discount;
      for (final l in p.lines) {
        final v = l.value + l.shippingShare;
        switch (l.kind) {
          case PurchaseLineKind.filament:
            filament += v;
            boughtG += l.quantity * 1000; // rolos de 1000 g no demo
          case PurchaseLineKind.component:
            component += v;
          case PurchaseLineKind.other:
            other += v;
        }
      }
    }
    final invested = InvestedBreakdown(
      total: _round(filament + component + other - discount, 2),
      filament: _round(filament, 2),
      component: _round(component, 2),
      other: _round(other, 2),
      discount: _round(discount, 2),
    );

    // vendas e lucro das encomendas do demo (as canceladas contam 0, pelos getters de Order)
    final all = await orders.fetchAll();
    final sales = _round(all.fold<double>(0, (s, o) => s + o.total), 2);
    final ordersProfit = _round(all.fold<double>(0, (s, o) => s + o.profit), 2);

    // custos fixos: valor mensal × meses pagos desde a compra mais antiga até este mês
    DateTime? since;
    for (final p in _items) {
      if (since == null || p.purchaseDate.isBefore(since)) since = p.purchaseDate;
    }
    var fixed = 0.0;
    if (since != null) {
      final periodStart = DateTime(since.year, since.month);
      final current = DateTime(_now().year, _now().month);
      for (final c in await fixedCosts.fetchAll()) {
        final from = c.startMonth.isAfter(periodStart) ? c.startMonth : periodStart;
        final end = c.endMonth;
        final to = end == null || end.isAfter(current) ? current : end;
        fixed += c.monthlyValue * _monthsBetween(from, to);
      }
    }
    fixed = _round(fixed, 2);
    final fixedUnconfirmed = (await fixedCosts.fetchAll()).where((c) => !c.datesConfirmed).length;
    final profit = _round(ordersProfit - fixed, 2);
    final recovered = invested.total > 0 ? _round(profit / invested.total * 100, 1) : 0.0;

    // desperdício: um exemplo coerente (84 % em stock, 12 % vendido, o resto perdido), com a regra da API
    final stockG = _round(boughtG * 0.84, 2);
    final soldG = _round(boughtG * 0.12, 2);
    final wasteG = _round(boughtG - stockG - soldG, 2);
    final wasteEuros = boughtG > 0 ? _round(wasteG * invested.filament / boughtG, 2) : 0.0;

    return InvestmentSummary(
      since: since,
      invested: invested,
      sales: sales,
      ordersProfit: ordersProfit,
      fixedCosts: fixed,
      fixedCostsUnconfirmed: fixedUnconfirmed,
      profit: profit,
      recoveredPct: recovered,
      waste: InvestmentWaste(
        boughtG: boughtG,
        stockG: stockG,
        soldG: soldG,
        grams: wasteG,
        euros: wasteEuros,
      ),
    );
  }
}
