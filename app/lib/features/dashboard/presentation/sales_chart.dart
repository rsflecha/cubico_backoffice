import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/dashboard/domain/month_summary.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/presentation/order_labels.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

/// O gráfico "Vendas e lucro" do Dashboard.
///
/// - escolhe-se o período: 7, 14 ou 30 dias;
/// - por cima, os totais do período e os do período anterior (para saber se foi melhor);
/// - ao abrir, as linhas crescem do zero; ao mudar de período, passam de umas para as outras;
/// - ao tocar num dia: uma linha vertical e uma caixa com a data e os dois valores.
///
/// As linhas são retas de dia a dia (as curvas desenhavam subidas que não aconteceram)
/// e o dia de hoje só aparece depois da primeira encomenda (ver [chartDays]).
class SalesChart extends StatefulWidget {
  const SalesChart({super.key, required this.orders, this.compact = false});

  final List<Order> orders;

  /// Telemóvel: menos datas por baixo.
  final bool compact;

  @override
  State<SalesChart> createState() => _SalesChartState();
}

class _SalesChartState extends State<SalesChart> {
  int _days = 14;

  /// false no primeiro frame: as linhas começam em 0 e o fl_chart anima até aos valores.
  bool _grown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _grown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = chartDays(widget.orders, now, days: _days);
    final totals = periodTotals(widget.orders, now, days: _days);
    final start = DateTime(now.year, now.month, now.day - (_days - 1));
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // título e período; no telemóvel o botão passa para baixo do título
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text("Vendas e lucro", style: theme.textTheme.titleMedium),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text("7 dias")),
                ButtonSegment(value: 14, label: Text("14 dias")),
                ButtonSegment(value: 30, label: Text("30 dias")),
              ],
              selected: {_days},
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              onSelectionChanged: (s) => setState(() => _days = s.first),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Totals(current: totals.current, previous: totals.previous),
        const SizedBox(height: 20),
        SizedBox(height: 240, child: _chart(days, start)),
        const SizedBox(height: 8),
        Row(
          children: [
            _Legend(color: theme.colorScheme.secondary, label: "Vendas"),
            const SizedBox(width: AppSpacing.lg),
            _Legend(color: AppStatusColors.of(context).success, label: "Lucro"),
          ],
        ),
      ],
    );
  }

  Widget _chart(List<ChartDay> days, DateTime start) {
    // cores só do tema: o gráfico segue o ThemeData (e um futuro modo escuro)
    final scheme = Theme.of(context).colorScheme;
    final status = AppStatusColors.of(context);
    final axis = TextStyle(fontSize: 12, color: scheme.onSurfaceVariant);
    final top = days.fold(0.0, (m, d) => d.sales > m ? d.sales : m);
    final step = niceStep(top);
    // o topo da escala: o múltiplo do passo logo acima do maior valor (com folga para a caixa)
    final maxY = ((top / step).floor() + 1) * step;

    List<FlSpot> spots(double Function(ChartDay) value) => [
      for (var i = 0; i < days.length; i++) FlSpot(i.toDouble(), _grown ? value(days[i]) : 0),
    ];

    LineChartBarData line(List<FlSpot> points, Color color, double areaAlpha, {Color? area}) => LineChartBarData(
      spots: points,
      color: color,
      barWidth: 3,
      isCurved: false,
      isStrokeCapRound: true,
      isStrokeJoinRound: true,
      // pontos só nos dias com valor: 14 bolinhas em cima do zero eram ruído
      dotData: FlDotData(
        checkToShowDot: (spot, bar) => spot.y != 0,
        getDotPainter: (spot, percent, bar, index) =>
            FlDotCirclePainter(radius: 3.5, color: color, strokeWidth: 2, strokeColor: scheme.surface),
      ),
      // a área por baixo da linha, a desvanecer até ao fundo
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            (area ?? color).withValues(alpha: areaAlpha),
            (area ?? color).withValues(alpha: 0),
          ],
        ),
      ),
    );

    // de quantos em quantos dias se escreve a data por baixo
    final labelEvery = switch (_days) {
      7 => 1,
      14 => widget.compact ? 4 : 2,
      _ => widget.compact ? 10 : 5,
    };

    return LineChart(
      // ao abrir e ao mudar de período: as linhas deslizam para os valores novos
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      LineChartData(
        minX: 0,
        // o eixo vai sempre até hoje, mesmo quando hoje ainda não tem ponto
        maxX: (_days - 1).toDouble(),
        minY: 0,
        maxY: maxY,
        lineBarsData: [
          line(spots((d) => d.sales), scheme.secondary, 0.45, area: scheme.secondaryContainer), // linha legível, área no dourado da marca
          line(spots((d) => d.profit), status.success, 0.16),
        ],
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: step,
          getDrawingHorizontalLine: (value) => FlLine(color: scheme.outlineVariant, strokeWidth: 1, dashArray: [4, 4]),
        ),
        lineTouchData: LineTouchData(
          // ao tocar: uma linha vertical tracejada e os pontos maiores
          getTouchedSpotIndicator: (bar, indexes) => [
            for (final _ in indexes)
              TouchedSpotIndicatorData(
                FlLine(color: scheme.onSurfaceVariant.withValues(alpha: 0.5), strokeWidth: 1.5, dashArray: [3, 3]),
                FlDotData(
                  getDotPainter: (spot, percent, b, index) => FlDotCirclePainter(
                    radius: 6,
                    color: bar.color ?? scheme.secondary,
                    strokeWidth: 2.5,
                    strokeColor: scheme.surface,
                  ),
                ),
              ),
          ],
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => scheme.primary,
            tooltipBorderRadius: AppRadius.large,
            tooltipPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (touched) => [
              for (final s in touched)
                LineTooltipItem(
                  // a data só na primeira linha da caixa
                  s.barIndex == 0 ? "${_weekdayDate(start, s.x.toInt())}\n" : "",
                  TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w600, fontSize: 12),
                  children: [
                    TextSpan(
                      text: "${s.barIndex == 0 ? "Vendas" : "Lucro"}: ${euro(s.y)}",
                      style: TextStyle(
                        color: s.barIndex == 0 ? scheme.secondaryContainer : scheme.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              interval: step,
              getTitlesWidget: (value, meta) => value == meta.max
                  ? const SizedBox.shrink() // o topo fica sem número: é só folga
                  : Text("${value.toInt()} €", style: axis),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: labelEvery.toDouble(),
              getTitlesWidget: (value, meta) {
                // o fl_chart desenha sempre a última data, fora do intervalo, colada à anterior
                if (value.toInt() % labelEvery != 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    shortDate(DateTime(start.year, start.month, start.day + value.toInt())),
                    style: axis,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// "sáb, 28 nov" para a caixa ao tocar.
  String _weekdayDate(DateTime start, int index) {
    const names = ["seg", "ter", "qua", "qui", "sex", "sáb", "dom"];
    final day = DateTime(start.year, start.month, start.day + index);
    return "${names[day.weekday - 1]}, ${shortDate(day)}";
  }
}

/// Os totais do período em grande e, por baixo, os do período anterior.
class _Totals extends StatelessWidget {
  const _Totals({required this.current, required this.previous});

  final PeriodTotals current;
  final PeriodTotals previous;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    Widget value(String label, double amount, double before, Color color) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: small),
        Text(
          euro(amount),
          style: AppTextStyles.mono.copyWith(fontSize: 22, fontWeight: FontWeight.w700, color: color),
        ),
        Text("período anterior: ${euro(before)}", style: small),
      ],
    );
    return Wrap(
      spacing: 32,
      runSpacing: 12,
      children: [
        value("Vendas", current.sales, previous.sales, scheme.secondary),
        // o lucro só fica vermelho se for negativo
        value("Lucro", current.profit, previous.profit, current.profit < 0 ? scheme.error : scheme.onSurface),
      ],
    );
  }
}

/// Um quadradinho de cor com o nome da linha.
class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, borderRadius: AppRadius.small),
        ),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}
