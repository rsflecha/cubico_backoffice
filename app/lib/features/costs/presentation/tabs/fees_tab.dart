import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/costs/domain/cost_calculator.dart';
import 'package:cubico_backoffice/features/costs/domain/sales_channel.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Separador "Taxas": o que cada canal de venda cobra, e o formulário para editar.
class FeesTab extends ConsumerStatefulWidget {
  const FeesTab({super.key});

  @override
  ConsumerState<FeesTab> createState() => _FeesTabState();
}

class _FeesTabState extends ConsumerState<FeesTab> {
  SalesChannel? _editing; // o canal em edição (null = formulário fechado)

  @override
  Widget build(BuildContext context) {
    final channels = ref.watch(salesChannelsProvider);

    return channels.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text("Erro: $error")),
      data: (list) => ListView(
        // no telemóvel, menos margem: sobra mais espaço para os campos
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width < 600 ? 12 : 24,
        ),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Taxas dos canais de venda",
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "O que cada canal fica de uma venda. Toca num canal para mudar as taxas. "
                    "As encomendas já feitas guardam as taxas da altura e não mudam.",
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_editing != null) ...[
                    const SizedBox(height: 16),
                    _FeesForm(
                      key: ValueKey(_editing!.id),
                      channel: _editing!,
                      onClose: () => setState(() => _editing = null),
                    ),
                  ],
                  const SizedBox(height: 8),
                  _table(list),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _table(List<SalesChannel> list) {
    const calc = CostCalculator();

    String pct(double v) => "${v.toStringAsFixed(1).replaceAll(".", ",")}%";

    /// O que o canal fica numa venda de 20 € (o exemplo da última coluna).
    double onTwenty(SalesChannel c) => calc.channelFees(
      price: 20,
      transactionPct: c.transactionFee,
      processingPct: c.processingFee,
      flatFee: c.flatFee,
      listingFee: c.listingFee,
    );

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 560
          // telemóvel: as 6 colunas não cabem; cada canal é uma linha com as
          // taxas por baixo do nome e o exemplo dos 20 € à direita
          ? Column(
              children: [
                for (final c in list) ...[
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                    selected: _editing?.id == c.id,
                    onTap: () => setState(() => _editing = c),
                    title: Text(
                      c.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      "Transação ${pct(c.transactionFee)} · processamento ${pct(c.processingFee)}"
                      " · fixo ${euro(c.flatFee)} · listagem ${euro(c.listingFee)}",
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          euro(onTwenty(c)),
                          style: AppTextStyles.mono.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          "em 20 €",
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  columnSpacing: 24,
                  horizontalMargin: 8,
                  showCheckboxColumn: false,
                  columns: const [
                    DataColumn(label: Text("Canal")),
                    DataColumn(label: Text("Transação"), numeric: true),
                    DataColumn(label: Text("Processamento"), numeric: true),
                    DataColumn(label: Text("Fixo por venda"), numeric: true),
                    DataColumn(label: Text("Listagem"), numeric: true),
                    DataColumn(
                      label: Text("Numa venda de 20 €"),
                      numeric: true,
                    ),
                  ],
                  rows: [
                    for (final c in list)
                      DataRow(
                        selected: _editing?.id == c.id,
                        onSelectChanged: (_) => setState(() => _editing = c),
                        cells: [
                          DataCell(
                            Text(
                              c.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              pct(c.transactionFee),
                              style: AppTextStyles.mono,
                            ),
                          ),
                          DataCell(
                            Text(
                              pct(c.processingFee),
                              style: AppTextStyles.mono,
                            ),
                          ),
                          DataCell(
                            Text(euro(c.flatFee), style: AppTextStyles.mono),
                          ),
                          DataCell(
                            Text(euro(c.listingFee), style: AppTextStyles.mono),
                          ),
                          DataCell(
                            Text(
                              euro(onTwenty(c)),
                              style: AppTextStyles.mono.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// O formulário de editar as taxas de um canal.
class _FeesForm extends ConsumerStatefulWidget {
  const _FeesForm({super.key, required this.channel, required this.onClose});

  final SalesChannel channel;
  final VoidCallback onClose;

  @override
  ConsumerState<_FeesForm> createState() => _FeesFormState();
}

class _FeesFormState extends ConsumerState<_FeesForm> {
  static const _calc = CostCalculator();

  late final _transaction = TextEditingController(
    text: _decimal(widget.channel.transactionFee),
  );
  late final _processing = TextEditingController(
    text: _decimal(widget.channel.processingFee),
  );
  late final _flat = TextEditingController(
    text: decimalField(widget.channel.flatFee),
  );
  late final _listing = TextEditingController(
    text: decimalField(widget.channel.listingFee),
  );

  var _saving = false;

  /// 6.5 → "6,5" (sem zeros a mais nas percentagens)
  static String _decimal(double v) =>
      v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1).replaceAll(".", ",");

  @override
  void dispose() {
    for (final c in [_transaction, _processing, _flat, _listing]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Junta o que está escrito no canal. Serve para o exemplo E para gravar.
  SalesChannel _draft() => widget.channel.copyWith(
    transactionFee: parseDecimal(_transaction.text),
    processingFee: parseDecimal(_processing.text),
    flatFee: parseDecimal(_flat.text),
    listingFee: parseDecimal(_listing.text),
  );

  String? _problem(SalesChannel d) {
    if (d.transactionFee < 0 ||
        d.processingFee < 0 ||
        d.flatFee < 0 ||
        d.listingFee < 0) {
      return "As taxas não podem ser negativas.";
    }
    if (d.transactionFee + d.processingFee >= 100) {
      return "As percentagens juntas têm de ficar abaixo de 100%.";
    }
    return null;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(salesChannelRepositoryProvider).update(_draft());
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Não foi possível guardar: $error")),
      );
      return;
    }
    ref.invalidate(salesChannelsProvider);
    if (!mounted) return;
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft();
    final problem = _problem(draft);
    final example = _calc.channelFees(
      price: 20,
      transactionPct: draft.transactionFee,
      processingPct: draft.processingFee,
      flatFee: draft.flatFee,
      listingFee: draft.listingFee,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.goldSurface,
        border: Border.all(color: AppColors.gold),
        borderRadius: AppRadius.large,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Taxas · ${widget.channel.name}",
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: "Fechar",
                onPressed: widget.onClose,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // com pouco espaço: um campo por linha; no meio: dois; largo: quatro
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final narrow = width < 560;
              final perRow = narrow ? 1 : (width < 900 ? 2 : 4);

              final fields = [
                _number(
                  _transaction,
                  "Taxa de transação",
                  "%",
                  hint: "Sobre o preço de venda.",
                ),
                _number(
                  _processing,
                  "Taxa de processamento",
                  "%",
                  hint: "O pagamento, também sobre o preço.",
                ),
                _number(
                  _flat,
                  "Fixo por venda",
                  "€",
                  hint: "Cobrado em cada venda.",
                ),
                _number(
                  _listing,
                  "Listagem",
                  "€",
                  hint: "O custo de pôr o anúncio.",
                ),
              ];

              final cost = Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text("Numa venda de 20 €, o canal fica com "),
                  Text(
                    euro(example),
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              );
              final buttons = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: widget.onClose,
                    child: const Text("Cancelar"),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving || problem != null ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text("Guardar"),
                  ),
                ],
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // os campos, em linhas de `perRow`
                  for (
                    var start = 0;
                    start < fields.length;
                    start += perRow
                  ) ...[
                    if (start > 0) const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (
                          var i = start;
                          i < start + perRow && i < fields.length;
                          i++
                        ) ...[
                          if (i > start) const SizedBox(width: 12),
                          Expanded(child: fields[i]),
                        ],
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: AppRadius.medium,
                    ),
                    // no telemóvel, os botões passam para uma linha própria
                    child: narrow
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              cost,
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: buttons,
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(child: cost),
                              buttons,
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
          if (problem != null) ...[
            const SizedBox(height: 8),
            Text(problem, style: const TextStyle(color: AppColors.danger)),
          ],
        ],
      ),
    );
  }

  Widget _number(
    TextEditingController c,
    String label,
    String unit, {
    String? hint,
  }) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: AppTextStyles.mono,
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        helperText: hint,
      ),
      onChanged: (_) => setState(() {}),
    );
  }
}
