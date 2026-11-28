import 'package:cubico_backoffice/features/purchases/domain/supplier_purchase.dart';

/// A data da compra mais recente de cada filamento (id do filamento → data).
///
/// É a mesma regra da API: vale a compra com a data mais recente, não a última a
/// ser lançada (lançar hoje uma compra antiga não muda o preço do filamento).
/// Filamentos sem compras não aparecem no mapa.
Map<int, DateTime> lastPurchaseDates(List<SupplierPurchase> purchases) {
  final dates = <int, DateTime>{};
  for (final purchase in purchases) {
    for (final line in purchase.lines) {
      final id = line.filamentId;
      if (line.kind != PurchaseLineKind.filament || id == null) continue;
      final current = dates[id];
      if (current == null || purchase.purchaseDate.isAfter(current)) {
        dates[id] = purchase.purchaseDate;
      }
    }
  }
  return dates;
}
