import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/dashboard/domain/dashboard_insights.dart';
import 'package:material_ui/material_ui.dart';

/// Barras horizontais «Produtos mais vendidos» deste mês: o nome, a barra (proporcional
/// às unidades do primeiro) e o valor escrito no fim — a barra nunca é a única pista.
class TopProductsBars extends StatelessWidget {
  const TopProductsBars({super.key, required this.products, required this.productName, this.showMoney = true});

  final List<ProductSales> products;
  final String Function(int? id) productName;

  /// O colaborador vê só as unidades, sem euros.
  final bool showMoney;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Text(
          "Ainda sem produtos vendidos este mês.",
          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
      );
    }
    final most = products.first.units; // já vêm ordenados: o primeiro é o maior

    return Column(
      children: [
        for (final p in products)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(productName(p.productId), overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      showMoney ? "${p.units} un. · ${euro(p.sales)}" : "${p.units} un.",
                      style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                // a barra: o leitor de ecrã já leu o nome e o valor acima, não precisa dela
                ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: AppRadius.round,
                    child: LinearProgressIndicator(
                      value: most == 0 ? 0 : p.units / most,
                      minHeight: 8,
                      color: scheme.secondary,
                      backgroundColor: scheme.surfaceContainerHighest,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
