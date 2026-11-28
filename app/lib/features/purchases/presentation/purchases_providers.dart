import 'package:cubico_backoffice/core/api/api_client.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/purchases/data/api_purchase_repository.dart';
import 'package:cubico_backoffice/features/purchases/data/demo_purchase_repository.dart';
import 'package:cubico_backoffice/features/purchases/domain/investment_summary.dart';
import 'package:cubico_backoffice/features/purchases/domain/purchase_repository.dart';
import 'package:cubico_backoffice/features/purchases/domain/supplier_purchase.dart';
import 'package:cubico_backoffice/features/stock/data/demo_stock_repository.dart';
import 'package:cubico_backoffice/features/stock/presentation/stock_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Qual é o repositório das compras a fornecedores. No demo, as compras enchem o stock do demo.
final purchaseRepositoryProvider = Provider<PurchaseRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoPurchaseRepository(
      stock: ref.watch(stockRepositoryProvider) as DemoStockRepository,
      orders: ref.watch(orderRepositoryProvider),
      fixedCosts: ref.watch(fixedCostRepositoryProvider),
    );
  }
  return ApiPurchaseRepository(ref.watch(dioProvider));
});

/// As compras, das mais recentes para as mais antigas.
/// Depois de gravar, quem chama faz `ref.invalidate(supplierPurchasesProvider)` (e o do stock e do resumo).
final supplierPurchasesProvider = FutureProvider<List<SupplierPurchase>>((ref) {
  return ref.watch(purchaseRepositoryProvider).fetchPurchases();
});

/// O resumo "Investimento e retorno".
/// Depende das encomendas, dos custos fixos e do stock: quando algum deles é invalidado (encomenda criada,
/// cancelada ou mudada; custo fixo gravado; acerto de stock), o resumo refaz-se sozinho.
final investmentSummaryProvider = FutureProvider<InvestmentSummary>((ref) async {
  final repository = ref.watch(purchaseRepositoryProvider);
  // espera (em paralelo) que cada um acabe de carregar, para o resumo não se refazer a meio; se algum falhar,
  // o resumo pede à API na mesma (que é quem faz as contas)
  await Future.wait([
    for (final dependency in [
      ref.watch(ordersProvider.future),
      ref.watch(fixedCostsProvider.future),
      ref.watch(filamentStockProvider.future),
    ])
      dependency.then<void>((_) {}, onError: (_) {}),
  ]);
  return repository.fetchInvestmentSummary();
});

/// Os fornecedores já usados (sem repetidos, por ordem alfabética), para sugerir ao escrever.
final supplierNamesProvider = Provider<List<String>>((ref) {
  final purchases = ref.watch(supplierPurchasesProvider).value ?? const <SupplierPurchase>[];
  final names = {for (final p in purchases) p.supplier.trim()}..remove("");
  return names.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
});
