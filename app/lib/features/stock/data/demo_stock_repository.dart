import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/costs/data/demo_filament_repository.dart';
import 'package:cubico_backoffice/features/costs/domain/filament.dart';
import 'package:cubico_backoffice/features/costs/domain/filament_repository.dart';
import 'package:cubico_backoffice/features/stock/domain/filament_movement.dart';
import 'package:cubico_backoffice/features/stock/domain/filament_stock.dart';
import 'package:cubico_backoffice/features/stock/domain/stock_repository.dart';
import 'package:cubico_backoffice/features/stock/domain/waste.dart';
import 'package:cubico_backoffice/features/stock/domain/weighing.dart';

/// O stock em memória, para o modo demo (sem servidor).
/// Começa vazio: enche-se com as compras a fornecedores (o DemoPurchaseRepository chama
/// [addPurchase]) e com os acertos. Só os filamentos com movimentos aparecem na lista.
class DemoStockRepository implements StockRepository {
  DemoStockRepository(this._filaments);

  final FilamentRepository _filaments;
  final Map<int, List<FilamentMovement>> _movements = {};
  int _nextId = 1;

  Future<void> _latency() => Future.delayed(const Duration(milliseconds: 300));

  double _stockOf(int filamentId) =>
      (_movements[filamentId] ?? const []).fold<double>(0, (sum, m) => sum + m.grams);

  Future<Filament> _filament(int id) async {
    final filaments = await _filaments.fetchAll();
    return filaments.firstWhere((f) => f.id == id, orElse: () => throw StateError("Filamento $id não existe."));
  }

  @override
  Future<List<FilamentStock>> fetchStock() async {
    await _latency();
    final filaments = await _filaments.fetchAll();
    return [
      for (final f in filaments)
        // só os filamentos ativos e com pelo menos um movimento têm linha de stock
        if (f.isActive && (_movements[f.id] ?? const []).isNotEmpty)
          FilamentStock(
            filamentId: f.id,
            stockG: _stockOf(f.id),
            spools: _stockOf(f.id) / f.spoolWeightG,
            minStockG: f.minStockG,
          ),
    ];
  }

  @override
  Future<List<FilamentMovement>> fetchMovements(int filamentId) async {
    await _latency();
    // o mais recente primeiro (o id cresce com o tempo)
    final list = List<FilamentMovement>.of(_movements[filamentId] ?? const []);
    list.sort((a, b) => b.id.compareTo(a.id));
    return list;
  }

  /// Só do demo (fora da interface): uma linha de filamento de uma compra a fornecedor
  /// mete os rolos no stock. [shippingShare] é a parte dos portes desta linha.
  /// O preço da compra passa a ser o do filamento (como na API; a calculadora de custo usa-o).
  Future<FilamentMovement> addPurchase(
    int filamentId, {
    required int spools,
    required double paidPrice,
    required double shippingShare,
  }) async {
    final f = await _filament(filamentId);
    final movement = FilamentMovement(
      id: _nextId++,
      type: MovementType.purchase,
      grams: (spools * f.spoolWeightG).toDouble(),
      spools: spools,
      paidPrice: paidPrice,
      shippingCost: shippingShare,
      userName: "Demo",
      createdAt: DateTime.now(),
    );
    (_movements[filamentId] ??= []).add(movement);
    // o preço da compra vai para o filamento por um caminho próprio: o update da ficha ignora-o
    final filaments = _filaments;
    if (filaments is DemoFilamentRepository) {
      filaments.setPurchasePrice(filamentId, paidPrice: paidPrice, shippingCost: shippingShare, spoolsInOrder: spools);
    } else {
      await filaments.update(f.copyWith(paidPrice: paidPrice, shippingCost: shippingShare, spoolsInOrder: spools));
    }
    return movement;
  }

  /// Só do demo: desfaz um movimento de compra (editar ou apagar a compra) com um estorno.
  void reverseMovement(int filamentId, int movementId) {
    final original = (_movements[filamentId] ?? const []).firstWhere((m) => m.id == movementId);
    _movements[filamentId]!.add(
      FilamentMovement(
        id: _nextId++,
        type: MovementType.reversal,
        grams: -original.grams,
        userName: "Demo",
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<FilamentMovement> recordAdjustment(
    int filamentId, {
    required int closedSpools,
    required List<double> openGrossG,
    String? note,
  }) async {
    await _latency();
    final f = await _filament(filamentId);
    final problem = weighingProblem(closedSpools: closedSpools, openGrossG: openGrossG, emptySpoolG: f.emptySpoolG);
    if (problem != null) throw StateError(problem);
    final total = weighedTotal(
      closedSpools: closedSpools,
      spoolWeightG: f.spoolWeightG,
      openGrossG: openGrossG,
      emptySpoolG: f.emptySpoolG,
    );
    final movement = FilamentMovement(
      id: _nextId++,
      type: MovementType.adjustment,
      grams: total - _stockOf(filamentId), // a diferença, mesmo que seja 0
      note: note,
      userName: "Demo",
      createdAt: DateTime.now(),
    );
    (_movements[filamentId] ??= []).add(movement);
    return movement;
  }

  @override
  Future<FilamentMovement> recordWaste(int filamentId, {required double grams, required String note}) async {
    await _latency();
    await _filament(filamentId); // rebenta se não existir
    final problem = wasteProblem(grams: grams, note: note, stockG: _stockOf(filamentId));
    if (problem != null) throw StateError(problem);
    final movement = FilamentMovement(
      id: _nextId++,
      type: MovementType.failure,
      grams: -roundGrams(grams),
      note: note.trim(),
      userName: "Demo",
      createdAt: DateTime.now(),
    );
    (_movements[filamentId] ??= []).add(movement);
    return movement;
  }
}
