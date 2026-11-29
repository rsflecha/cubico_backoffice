import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/purchases/domain/supplier_purchase.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_providers.dart';
import 'package:cubico_backoffice/features/purchases/presentation/widgets/purchase_form_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Separador "Compras a fornecedores": a lista das compras e o botão de registar.
/// Tocar numa compra abre-a para editar ou apagar.
class PurchasesTab extends ConsumerWidget {
  const PurchasesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchases = ref.watch(supplierPurchasesProvider);

    return purchases.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Não foi possível carregar as compras: $error", textAlign: TextAlign.center),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => ref.invalidate(supplierPurchasesProvider),
              child: const Text("Tentar outra vez"),
            ),
          ],
        ),
      ),
      data: (list) => ListView(
        // no telemóvel, menos margem: sobra mais espaço
        padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 12 : 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Text("Compras a fornecedores", style: Theme.of(context).textTheme.titleMedium),
                      OutlinedButton.icon(
                        onPressed: () => showPurchaseFormDialog(context),
                        icon: const Icon(Icons.add),
                        label: const Text("Registar compra"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Tudo o que compraste para a loja. O filamento entra no stock; o resto conta para o investimento.",
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                      child: Text("Ainda não há compras. Lança também as antigas, com a data verdadeira."),
                    )
                  else
                    for (final p in list) ...[
                      const Divider(height: 1),
                      _row(context, p),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, SupplierPurchase p) {
    final n = p.lines.length;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      onTap: () => showPurchaseFormDialog(context, purchase: p),
      title: Text(p.supplier),
      subtitle: Text("${purchaseDateText(p.purchaseDate)} · $n ${n == 1 ? "linha" : "linhas"}"),
      trailing: Text(euro(p.total), style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.w700)),
    );
  }
}
