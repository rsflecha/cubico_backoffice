import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/purchases/domain/investment_summary.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// "Investimento e retorno": quanto se gastou, quanto já voltou e quanto filamento se perdeu.
/// Só para o administrador (o colaborador não vê custos).
class InvestmentCard extends ConsumerWidget {
  const InvestmentCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!(ref.watch(sessionProvider)?.isAdmin ?? false)) return const SizedBox.shrink();
    final summary = ref.watch(investmentSummaryProvider);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        // um erro nunca vira 0 €: mostra-se "—" e deixa-se tentar outra vez
        child: summary.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => _LoadError(onRetry: () => ref.invalidate(investmentSummaryProvider)),
          data: (s) => _Content(summary: s),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.summary});

  final InvestmentSummary summary;

  /// O desperdício, ou "—" quando a conta não é de confiança.
  Widget _waste(BuildContext context, InvestmentWaste w) {
    final small = Theme.of(context).textTheme.bodySmall;
    final String value;
    final String note;
    switch (w.reason) {
      case "missing_adjustments":
        value = "—";
        final n = w.filamentsMissingAdjustment;
        note = "falta acertar $n ${n == 1 ? "filamento" : "filamentos"}";
      case "negative":
        value = "—";
        note = "faltam compras ou o acerto";
      default:
        final grams = w.grams;
        final euros = w.euros;
        if (grams == null || euros == null) {
          value = "—";
          note = "sem dados para calcular";
        } else {
          value = "${gramsText(grams)} ≈ ${euro(euros)}";
          // fica uma palavra: é uma estimativa (as vendas antigas contam a receita de hoje)
          note = "estimativa";
        }
    }
    return _Line(label: "Desperdício", value: value, note: note, noteStyle: small);
  }

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final since = s.since;
    final invested = s.invested;
    final withoutPurchase = s.waste.filamentsSoldWithoutPurchase;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text("Investimento e retorno", style: Theme.of(context).textTheme.titleMedium),
        Text(
          since == null ? "sem compras lançadas" : "desde ${monthYearText(since)}",
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        _Line(
          label: "Investido",
          value: euro(invested.total),
          note:
              "filamento ${euro(invested.filament)} · componentes ${euro(invested.component)} · "
              "outros ${euro(invested.other)}"
              // os descontos dos vendedores já saíram do total; só se mostram quando há
              "${invested.discount > 0 ? " · descontos −${euro(invested.discount)}" : ""}",
        ),
        _Line(label: "Vendas", value: euro(s.sales)),
        _Line(
          label: "Lucro",
          value: euro(s.profit),
          note: "depois de ${euro(s.fixedCosts)} de custos fixos",
        ),
        if (s.fixedCostsUnconfirmed > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              "${s.fixedCostsUnconfirmed} ${s.fixedCostsUnconfirmed == 1 ? "custo fixo" : "custos fixos"} "
              "por confirmar — o lucro pode estar alto",
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 4),
        Text(
          "Recuperado ${percentText(s.recoveredPct)} do investido",
          style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.w700),
        ),
        const Divider(height: 24),
        _waste(context, s.waste),
        if (withoutPurchase > 0) ...[
          const SizedBox(height: 8),
          Text(
            "$withoutPurchase ${withoutPurchase == 1 ? "filamento vendido" : "filamentos vendidos"} sem compra lançada",
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }
}

/// Uma linha "nome ........ valor", com uma nota pequena por baixo.
class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.note, this.noteStyle});

  final String label;
  final String value;
  final String? note;
  final TextStyle? noteStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Text(value, style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          if (note != null) Text(note!, style: noteStyle ?? Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// O que se mostra quando o resumo não carrega.
class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text("Investimento e retorno", style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text("—", style: AppTextStyles.mono.copyWith(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text("Não foi possível carregar o investimento."),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(onPressed: onRetry, child: const Text("Tentar outra vez")),
        ),
      ],
    );
  }
}
