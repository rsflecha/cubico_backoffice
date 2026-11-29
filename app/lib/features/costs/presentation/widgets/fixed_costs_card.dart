import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/costs/domain/fixed_cost.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// O cartão dos custos fixos mensais: a lista, o total, e juntar, mudar ou apagar.
class FixedCostsCard extends ConsumerWidget {
  const FixedCostsCard({super.key});

  /// Corre uma gravação e mostra o erro, se houver.
  Future<void> _run(BuildContext context, WidgetRef ref, Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Não foi possível guardar: $error")),
        );
      }
      return;
    }
    ref.invalidate(fixedCostsProvider);
  }

  /// Abre a janela para criar (cost == null) ou mudar um custo fixo.
  Future<void> _edit(BuildContext context, WidgetRef ref, FixedCost? cost) async {
    final result = await showDialog<FixedCost>(
      context: context,
      builder: (context) => _FixedCostDialog(initial: cost),
    );
    if (result == null || !context.mounted) return;
    final repository = ref.read(fixedCostRepositoryProvider);
    await _run(
      context,
      ref,
      () => cost == null ? repository.create(result) : repository.update(result),
    );
  }

  /// "desde janeiro de 2026" ou "de janeiro de 2026 a março de 2026".
  static String _period(FixedCost c) {
    final end = c.endMonth;
    return end == null
        ? "desde ${monthYearText(c.startMonth)}"
        : "de ${monthYearText(c.startMonth)} a ${monthYearText(end)}";
  }

  /// Os meses de início guardados nos custos por confirmar, assim: "03/2026" ou "03/2026 e 11/2026".
  static String _pendingMonths(List<FixedCost> list) {
    final months = {
      for (final c in list)
        if (!c.datesConfirmed) c.startMonth.year * 100 + c.startMonth.month,
    }.toList()..sort();
    return months.map((m) => "${(m % 100).toString().padLeft(2, "0")}/${m ~/ 100}").join(" e ");
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final costs = ref.watch(fixedCostsProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: costs.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Text("Erro: $error"),
          data: (list) {
            // só o que se paga neste mês: os custos já terminados não contam
            final now = DateTime.now();
            final total = list.where((c) => c.isActiveIn(now.year, now.month)).fold(0.0, (sum, c) => sum + c.monthlyValue);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text("Custos fixos (por mês)", style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  "Pagam-se todos os meses, venda-se muito ou pouco. "
                  "Não entram no lucro de cada encomenda: o Dashboard tira-os ao lucro do mês.",
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                // enquanto houver custos com as datas por confirmar, o retorno do Dashboard fica errado
                if (list.any((c) => !c.datesConfirmed)) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: AppRadius.medium,
                    ),
                    child: Text(
                      "Confirma o mês de início de cada custo fixo "
                      "(entraram como ${_pendingMonths(list)}). "
                      "Sem isto o retorno no Dashboard fica errado.",
                      style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                for (final c in list)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.name),
                    subtitle: Text(c.datesConfirmed ? _period(c) : "${_period(c)} · por confirmar"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(euro(c.monthlyValue), style: AppTextStyles.mono),
                        IconButton(
                          tooltip: "Apagar",
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _run(
                            context,
                            ref,
                            () => ref.read(fixedCostRepositoryProvider).delete(c.id),
                          ),
                        ),
                      ],
                    ),
                    onTap: () => _edit(context, ref, c),
                  ),
                const Divider(),
                Row(
                  children: [
                    const Expanded(
                      child: Text("Total por mês", style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Text(
                      euro(total),
                      style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 48), // alinhado com os valores de cima (o espaço do caixote)
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _edit(context, ref, null),
                    icon: const Icon(Icons.add),
                    label: const Text("Juntar custo fixo"),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A janela de um custo fixo: tem os seus controllers, e deita-os fora no momento certo.
class _FixedCostDialog extends StatefulWidget {
  const _FixedCostDialog({this.initial});

  final FixedCost? initial;

  @override
  State<_FixedCostDialog> createState() => _FixedCostDialogState();
}

class _FixedCostDialogState extends State<_FixedCostDialog> {
  late final _name = TextEditingController(text: widget.initial?.name ?? "");
  late final _value = TextEditingController(
    text: widget.initial == null ? "" : decimalField(widget.initial!.monthlyValue),
  );

  // um custo por confirmar abre com o início VAZIO: o mês guardado é só o da migração e «Guardar» não o pode confirmar sem querer
  late final _start = TextEditingController(
    text: widget.initial == null
        ? _monthField(DateTime.now())
        : (widget.initial!.datesConfirmed ? _monthField(widget.initial!.startMonth) : ""),
  );
  late final _end = TextEditingController(
    text: widget.initial?.endMonth == null ? "" : _monthField(widget.initial!.endMonth!),
  );

  /// Um mês para o campo: DateTime(2026, 3) → "03/2026".
  static String _monthField(DateTime d) => "${d.month.toString().padLeft(2, "0")}/${d.year}";

  /// Lê "MM/AAAA" (dia 1); null se não for um mês válido.
  static DateTime? _parseMonth(String text) {
    final m = RegExp(r"^(\d{1,2})/(\d{4})$").firstMatch(text.trim());
    if (m == null) return null;
    final month = int.parse(m.group(1)!);
    if (month < 1 || month > 12) return null;
    return DateTime(int.parse(m.group(2)!), month);
  }

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _name.dispose();
    _value.dispose();
    super.dispose();
  }

  String? _error; // o problema a mostrar por baixo dos campos (null = nenhum)

  /// O que está mal no que foi escrito, ou null se está tudo bem.
  String? _problem(String name, double value, DateTime? start, DateTime? end) {
    if (name.isEmpty) return "Falta o nome.";
    if (value <= 0) return "O valor por mês tem de ser maior do que 0.";
    if (_start.text.trim().isEmpty) return "Falta o mês de início.";
    if (start == null) return "O mês de início tem de ser assim: 03/2026.";
    if (_end.text.trim().isNotEmpty && end == null) return "O mês de fim tem de ser assim: 03/2026.";
    if (end != null && end.isBefore(start)) return "O mês de fim não pode ser antes do mês de início.";
    return null;
  }

  void _submit() {
    final name = _name.text.trim();
    final value = parseDecimal(_value.text);
    final start = _parseMonth(_start.text);
    final end = _parseMonth(_end.text);
    final problem = _problem(name, value, start, end);
    if (problem != null) {
      setState(() => _error = problem); // antes, "Guardar" não fazia nada e não dizia porquê
      return;
    }
    // gravar daqui é o Rui a confirmar as datas
    final initial = widget.initial;
    Navigator.pop(
      context,
      initial == null
          ? FixedCost(
              id: 0,
              name: name,
              monthlyValue: value,
              startMonth: start!,
              endMonth: end,
              datesConfirmed: true,
            )
          : initial.copyWith(
              name: name,
              monthlyValue: value,
              startMonth: start!,
              endMonth: end,
              datesConfirmed: true,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? "Novo custo fixo" : "Custo fixo"),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: const InputDecoration(labelText: "Nome", hintText: "Ex.: Etsy Plus"),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _value,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: "Valor por mês", suffixText: "€"),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _start,
              decoration: const InputDecoration(labelText: "Mês de início", hintText: "MM/AAAA"),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _end,
              decoration: const InputDecoration(
                labelText: "Mês de fim (se foi cancelado)",
                hintText: "MM/AAAA; vazio = ainda se paga",
              ),
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
        FilledButton(onPressed: _submit, child: const Text("Guardar")),
      ],
    );
  }
}
