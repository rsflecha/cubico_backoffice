import 'package:cubico_backoffice/features/stock/domain/filament_movement.dart';
import 'package:cubico_backoffice/features/stock/domain/filament_stock.dart';

abstract interface class StockRepository {
  /// O stock atual de cada filamento.
  Future<List<FilamentStock>> fetchStock();

  /// O histórico de um filamento, do mais recente para o mais antigo.
  Future<List<FilamentMovement>> fetchMovements(int filamentId);

  /// Acerta o stock pelo que se pesou: rolos fechados + peso bruto de cada rolo aberto.
  Future<FilamentMovement> recordAdjustment(
    int filamentId, {
    required int closedSpools,
    required List<double> openGrossG,
    String? note,
  });

  /// Gasto fora das encomendas (peça para casa, impressão falhada): tira [grams] ao stock,
  /// com uma nota a dizer para que foi. Fica no histórico como falha.
  Future<FilamentMovement> recordWaste(int filamentId, {required double grams, required String note});
}
