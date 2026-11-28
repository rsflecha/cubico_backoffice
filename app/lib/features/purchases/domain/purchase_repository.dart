import 'package:cubico_backoffice/features/purchases/domain/investment_summary.dart';
import 'package:cubico_backoffice/features/purchases/domain/supplier_purchase.dart';

abstract interface class PurchaseRepository {
  /// Todas as compras, das mais recentes para as mais antigas.
  Future<List<SupplierPurchase>> fetchPurchases();

  /// Regista uma compra. O `id` e o `total` do rascunho são ignorados.
  Future<SupplierPurchase> createPurchase(SupplierPurchase draft);

  /// Corrige uma compra (o stock acompanha).
  Future<SupplierPurchase> updatePurchase(SupplierPurchase draft);

  /// Apaga uma compra (desfaz o efeito no stock).
  Future<void> deletePurchase(int id);

  /// Investido, retorno e desperdício.
  Future<InvestmentSummary> fetchInvestmentSummary();
}
