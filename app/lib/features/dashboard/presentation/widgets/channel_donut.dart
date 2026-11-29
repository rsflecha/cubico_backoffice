import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/dashboard/domain/dashboard_insights.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

/// Donut «Vendas por canal» deste mês: o total ao centro e, ao lado (ou por baixo,
/// em ecrã estreito), cada canal com o nome, a % e o valor escritos — a cor nunca é a única pista.
class ChannelDonut extends StatelessWidget {
  const ChannelDonut({super.key, required this.channels, required this.channelName});

  final List<ChannelSales> channels;

  /// O nome do canal a partir do id (null = «Outros»).
  final String Function(int? id) channelName;

  /// As cores das fatias, todas do tema, pela ordem do maior para o menor.
  static List<Color> palette(ColorScheme scheme) => [
    scheme.primary,
    scheme.secondaryContainer,
    scheme.secondary,
    scheme.outline,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (channels.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Text(
          "Ainda sem vendas este mês.",
          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
      );
    }

    final colors = palette(scheme);
    final total = channels.fold(0.0, (s, c) => s + c.sales);
    final orders = channels.fold(0, (s, c) => s + c.orders);
    double pct(ChannelSales c) => c.sales / total * 100;
    final first = channels.first;

    final donut = SizedBox.square(
      dimension: 168,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              startDegreeOffset: -90, // a fatia maior começa às 12 horas
              sectionsSpace: 2, // a folga entre fatias mostra o fundo: separa as cores parecidas
              centerSpaceRadius: 58,
              sections: [
                for (var i = 0; i < channels.length; i++)
                  PieChartSectionData(
                    value: channels[i].sales,
                    color: colors[i % colors.length],
                    radius: 22,
                    showTitle: false,
                  ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                child: Text(euro(total), style: AppTextStyles.mono.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              Text(
                orders == 1 ? "1 encomenda" : "$orders encomendas",
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );

    final legend = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < channels.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(color: colors[i % colors.length], borderRadius: AppRadius.small),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(channelName(channels[i].channelId), overflow: TextOverflow.ellipsis)),
                const SizedBox(width: AppSpacing.sm),
                Text(percentText(pct(channels[i])), style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(width: AppSpacing.md),
                Text(euro(channels[i].sales), style: AppTextStyles.mono),
              ],
            ),
          ),
      ],
    );

    // a frase que diz o essencial (e o que o leitor de ecrã lê primeiro)
    final summary = Text(
      "${channelName(first.channelId)} fez ${percentText(pct(first))} das vendas do mês.",
      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 420;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Row(
                children: [
                  donut,
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(child: legend),
                ],
              )
            else ...[
              Center(child: donut),
              const SizedBox(height: AppSpacing.md),
              legend,
            ],
            const SizedBox(height: AppSpacing.md),
            summary,
          ],
        );
      },
    );
  }
}
