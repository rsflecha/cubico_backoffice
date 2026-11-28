import 'package:cubico_backoffice/features/costs/domain/filament.dart';
import 'package:cubico_backoffice/features/costs/domain/filament_repository.dart';

class DemoFilamentRepository implements FilamentRepository {
  final List<Filament> _items = [
    Filament(
      id: 1,
      material: "PLA",
      brand: "Bambu Lab",
      colorName: "Black Basic",
      colorHex: "#1F2937",   // Black Basic
      listPrice: 26.86,
      paidPrice: 13.43,
      emptySpoolG: 250,
    ),
    Filament(
      id: 2,
      material: "PETG",
      brand: "Bambu Lab",
      colorName: "Translucent",
      colorHex: "#E5E7EB",   // Translucent
      listPrice: 23.76,
      paidPrice: 11.88,
    ),
    Filament(
      id: 3,
      material: "PLA",
      brand: "Bambu Lab",
      colorName: "Orange Basic",
      colorHex: "#EA580C",   // Orange Basic
      listPrice: 23.76,
      paidPrice: 11.88,
    ),
  ];

  int _nextId = 4;

  @override
  Future<Filament> create(Filament draft) async {
    await _latency();
    // como a API: até à primeira compra, conta pelo preço normal, sem portes
    final created = draft.copyWith(
      id: _nextId++,
      paidPrice: draft.listPrice,
      shippingCost: 0,
      spoolsInOrder: 1,
    );
    _items.add(created);
    return created;
  }

  @override
  Future<Filament> update(Filament filament) async {
    await _latency();
    final index = _items.indexWhere((f) => f.id == filament.id);
    if (index == -1) throw StateError("Filamento ${filament.id} não existe.");
    // como a API: o preço pago, os portes e os rolos da encomenda vêm das compras, não da ficha
    final old = _items[index];
    final saved = filament.copyWith(
      paidPrice: old.paidPrice,
      shippingCost: old.shippingCost,
      spoolsInOrder: old.spoolsInOrder,
    );
    _items[index] = saved;
    return saved;
  }

  /// Só do demo: o que uma compra escreve no filamento (na API, é a compra a fornecedor).
  /// A ficha não muda estes valores: o `update` ignora-os.
  void setPurchasePrice(
    int id, {
    required double paidPrice,
    required double shippingCost,
    required int spoolsInOrder,
  }) {
    final index = _items.indexWhere((f) => f.id == id);
    if (index == -1) throw StateError("Filamento $id não existe.");
    _items[index] = _items[index].copyWith(
      paidPrice: paidPrice,
      shippingCost: shippingCost,
      spoolsInOrder: spoolsInOrder,
    );
  }

  Future<void> _latency() => Future.delayed(const Duration(milliseconds: 300));

  @override
  Future<List<Filament>> fetchAll() async {
    await _latency();
    return List<Filament>.of(_items);
  }

}
