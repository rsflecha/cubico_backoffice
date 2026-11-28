import 'package:cubico_backoffice/core/api/api_exception.dart';
import 'package:cubico_backoffice/features/purchases/domain/investment_summary.dart';
import 'package:cubico_backoffice/features/purchases/domain/purchase_repository.dart';
import 'package:cubico_backoffice/features/purchases/domain/supplier_purchase.dart';
import 'package:dio/dio.dart';

/// As compras a fornecedores e o resumo do investimento, vindos da API (só administrador).
class ApiPurchaseRepository implements PurchaseRepository {
  ApiPurchaseRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<SupplierPurchase>> fetchPurchases() => apiCall(() async {
        final response = await _dio.get<List<dynamic>>("/supplier-purchases");
        return response.data!.map((e) => SupplierPurchase.fromJson(e as Map<String, dynamic>)).toList();
      });

  @override
  Future<SupplierPurchase> createPurchase(SupplierPurchase draft) => apiCall(() async {
        final response = await _dio.post<Map<String, dynamic>>("/supplier-purchases", data: draft.toJson());
        return SupplierPurchase.fromJson(response.data!);
      });

  @override
  Future<SupplierPurchase> updatePurchase(SupplierPurchase draft) => apiCall(() async {
        final response = await _dio.put<Map<String, dynamic>>("/supplier-purchases/${draft.id}", data: draft.toJson());
        return SupplierPurchase.fromJson(response.data!);
      });

  @override
  Future<void> deletePurchase(int id) => apiCall(() async {
        await _dio.delete<void>("/supplier-purchases/$id");
      });

  @override
  Future<InvestmentSummary> fetchInvestmentSummary() => apiCall(() async {
        final response = await _dio.get<Map<String, dynamic>>("/investment-summary");
        return InvestmentSummary.fromJson(response.data!);
      });
}
