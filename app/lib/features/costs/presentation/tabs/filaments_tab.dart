import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/colors.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/costs/domain/cost_calculator.dart';
import 'package:cubico_backoffice/features/costs/domain/filament.dart';
import 'package:cubico_backoffice/features/costs/domain/same_brand.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/purchases/domain/last_purchase.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Separador "Filamentos": a tabela com o custo real de cada rolo, e o formulário para criar ou editar.
class FilamentsTab extends ConsumerStatefulWidget {
  const FilamentsTab({super.key});

  @override
  ConsumerState<FilamentsTab> createState() => _FilamentsTabState();
}

class _FilamentsTabState extends ConsumerState<FilamentsTab> {
  // NOVO: o que o formulário está a mostrar
  var _formOpen = false; // o formulário está aberto?
  Filament? _editing; // null = filamento novo; senão, o que se está a editar

  void _openNew() => setState(() {
    _formOpen = true;
    _editing = null;
  });

  void _openEdit(Filament f) => setState(() {
    _formOpen = true;
    _editing = f;
  });

  void _close() => setState(() {
    _formOpen = false;
    _editing = null;
  });

  @override
  Widget build(BuildContext context) {
    final filaments = ref.watch(filamentsProvider);
    // de que compra vem o preço de cada filamento (enquanto as compras não chegam, nada se mostra)
    final purchases = ref.watch(supplierPurchasesProvider).value;
    final lastPurchase = purchases == null ? null : lastPurchaseDates(purchases);

    return filaments.when(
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Filamentos",
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      // NOVO: o botão para criar
                      OutlinedButton.icon(
                        onPressed: _formOpen ? null : _openNew,
                        icon: const Icon(Icons.add),
                        label: const Text("Adicionar filamento"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "O preço pago e os portes vêm da compra mais recente de cada filamento "
                    "(Compras a fornecedores); para os mudar, corrige a compra. "
                    "Um filamento ainda sem compras conta pelo preço normal.",
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  // NOVO: o formulário, quando está aberto
                  if (_formOpen) ...[
                    const SizedBox(height: 16),
                    _FilamentForm(
                      key: ValueKey(_editing?.id),
                      initial: _editing,
                      onClose: _close,
                    ),
                  ],
                  const SizedBox(height: 8),
                  if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                      child: Text("Ainda não há filamentos."),
                    )
                  else
                    _table(list, lastPurchase),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// "compra de 20/11/2026" ou "sem compras"; null enquanto as compras não chegaram.
  static String? _origin(Map<int, DateTime>? lastPurchase, Filament f) {
    if (lastPurchase == null) return null;
    final date = lastPurchase[f.id];
    return date == null ? "sem compras" : "compra de ${dateText(date)}";
  }

  Widget _table(List<Filament> list, Map<int, DateTime>? lastPurchase) {
    const calc = CostCalculator();

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 560
          ? _list(list, calc, lastPurchase)
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  columnSpacing: 24,
                  horizontalMargin: 8,
                  showCheckboxColumn: false,
                  columns: const [
                    DataColumn(label: Text("Tipo")),
                    DataColumn(label: Text("Marca")),
                    DataColumn(label: Text("Cor")),
                    DataColumn(label: Text("Rolo"), numeric: true),
                    DataColumn(label: Text("Preço normal"), numeric: true),
                    DataColumn(label: Text("Preço pago"), numeric: true),
                    DataColumn(label: Text("Portes por rolo"), numeric: true),
                    DataColumn(label: Text("€/kg"), numeric: true),
                  ],
                  rows: [
                    for (final f in list)
                      DataRow(
                        // NOVO: a linha em edição fica pintada, e tocar numa linha abre-a
                        selected: _editing?.id == f.id,
                        onSelectChanged: (_) => _openEdit(f),
                        cells: [
                          DataCell(Text(f.material)),
                          DataCell(Text(f.brand ?? "—")),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 6,
                                  backgroundColor: colorFromHex(f.colorHex),
                                ),
                                const SizedBox(width: 8),
                                Text(f.colorName),
                              ],
                            ),
                          ),
                          DataCell(Text(_spoolLabel(f.spoolWeightG))),
                          DataCell(
                            Text(
                              euro(f.listPrice),
                              style: AppTextStyles.mono.copyWith(
                                color: AppColors.textMuted,
                                decoration: f.discountPct > 0
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (f.discountPct > 0) ...[
                                  _DiscountBadge(f.discountPct),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  euro(f.paidPrice),
                                  style: AppTextStyles.mono.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (_origin(lastPurchase, f) case final origin?) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    origin,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          DataCell(
                            Text(
                              euro(f.shippingCost / f.spoolsInOrder),
                              style: AppTextStyles.mono.copyWith(
                                color: f.shippingCost == 0
                                    ? AppColors.textMuted
                                    : null,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              euro(calc.filamentPricePerKg(f)),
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

  /// No telemóvel, a tabela de 8 colunas não cabe: cada rolo é uma linha com
  /// o essencial (cor, tipo e marca, preço pago, portes) e o €/kg à direita.
  Widget _list(
    List<Filament> list,
    CostCalculator calc,
    Map<int, DateTime>? lastPurchase,
  ) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Column(
      children: [
        for (final f in list) ...[
          const Divider(height: 1),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            selected:
                _editing?.id == f.id, // o que está a ser editado fica destacado
            onTap: () => _openEdit(f),
            leading: CircleAvatar(
              radius: 12,
              backgroundColor: colorFromHex(f.colorHex),
            ),
            title: Text(
              "${f.colorName} · ${f.material}${f.brand == null ? "" : " · ${f.brand}"}",
            ),
            subtitle: Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  "${_spoolLabel(f.spoolWeightG)} · pago ${euro(f.paidPrice)}",
                  style: small,
                ),
                if (f.discountPct > 0) _DiscountBadge(f.discountPct),
                if (f.shippingCost > 0)
                  Text(
                    "· portes ${euro(f.shippingCost / f.spoolsInOrder)}",
                    style: small,
                  ),
                if (_origin(lastPurchase, f) case final origin?)
                  Text("· $origin", style: small),
              ],
            ),
            trailing: Text(
              euroPer(calc.filamentPricePerKg(f), "kg"),
              style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ],
    );
  }
}

/// 1000 → "1 kg"; 500 → "500 g".
String _spoolLabel(int grams) {
  if (grams >= 1000 && grams % 1000 == 0) return "${grams ~/ 1000} kg";
  if (grams >= 1000) return "${(grams / 1000).toStringAsFixed(1)} kg";
  return "$grams g";
}

/// NOVO: o formulário de criar ou editar um filamento.
class _FilamentForm extends ConsumerStatefulWidget {
  const _FilamentForm({super.key, this.initial, required this.onClose});

  final Filament? initial; // null = novo
  final VoidCallback
  onClose; // chamada para fechar (ao cancelar ou depois de guardar)

  @override
  ConsumerState<_FilamentForm> createState() => _FilamentFormState();
}

class _FilamentFormState extends ConsumerState<_FilamentForm> {
  static const _calc = CostCalculator();

  late final _material = TextEditingController(
    text: widget.initial?.material ?? "",
  );
  late final _brand = TextEditingController(text: widget.initial?.brand ?? "");
  late final _colorName = TextEditingController(
    text: widget.initial?.colorName ?? "",
  );
  late final _colorHex = TextEditingController(
    text: widget.initial?.colorHex ?? "",
  );
  late final _weight = TextEditingController(
    text: "${widget.initial?.spoolWeightG ?? 1000}",
  );
  late final _emptySpool = TextEditingController(
    text: "${widget.initial?.emptySpoolG ?? 0}",
  );
  late final _listPrice = TextEditingController(
    text: widget.initial == null ? "" : decimalField(widget.initial!.listPrice),
  );
  // O preço pago, os portes e os rolos da encomenda não estão no formulário:
  // vêm das compras a fornecedores (e a API ignora-os ao editar).

  var _saving = false;

  @override
  void dispose() {
    for (final c in [
      _material,
      _brand,
      _colorName,
      _colorHex,
      _weight,
      _emptySpool,
      _listPrice,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Junta o que está escrito num filamento. Serve para a pré-visualização E para gravar.
  Filament _draft() {
    final brand = _brand.text.trim();
    final hex = _colorHex.text.trim();
    final list = parseDecimal(_listPrice.text);
    final initial = widget.initial;

    return Filament(
      id: widget.initial?.id ?? 0,
      material: _material.text.trim(),
      brand: brand.isEmpty ? null : brand,
      colorName: _colorName.text.trim(),
      colorHex: hex.isEmpty ? null : hex,
      spoolWeightG: parseDecimal(_weight.text).round(),
      emptySpoolG: parseDecimal(_emptySpool.text).round(), // vazio = 0
      listPrice: list,
      // editar: ficam os da última compra; novo: conta pelo preço normal até à primeira compra
      paidPrice: initial?.paidPrice ?? list,
      shippingCost: initial?.shippingCost ?? 0,
      spoolsInOrder: initial?.spoolsInOrder ?? 1,
      // os campos que o formulário não mostra ficam como estavam
      minStockG: widget.initial?.minStockG ?? 250,
      isActive: widget.initial?.isActive ?? true,
    );
  }

  /// O primeiro problema que impede de gravar, ou null se estiver tudo bem.
  String? _problem(Filament d) {
    if (d.material.isEmpty) return "Escreve o tipo (PLA, PETG…).";
    if (d.colorName.isEmpty) return "Escreve o nome da cor.";
    if (d.spoolWeightG <= 0) return "O peso do rolo tem de ser maior do que 0.";
    if (d.emptySpoolG < 0) return "O carretel vazio não pode ser negativo.";
    if (d.listPrice <= 0) return "Escreve o preço normal do rolo.";
    return null;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final repository = ref.read(filamentRepositoryProvider);
    final draft = _draft();

    try {
      if (widget.initial == null) {
        await repository.create(draft);
      } else {
        await repository.update(draft);
      }
    } catch (error) {
      // correu mal: volta a ligar o botão e mostra o erro
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Não foi possível guardar: $error")),
      );
      return;
    }

    ref.invalidate(filamentsProvider);
    if (!mounted) return;

    // a tara costuma ser igual para a mesma marca: oferece copiá-la
    // só se a tara foi mexida e tem valor (0 = por preencher, não se espalha)
    final tareChanged =
        draft.emptySpoolG > 0 &&
        draft.emptySpoolG != (widget.initial?.emptySpoolG ?? 0);
    var others = <Filament>[];
    if (tareChanged) {
      try {
        others = sameBrandOthers(
          await ref.read(filamentsProvider.future),
          draft,
        );
      } catch (_) {
        // a gravação já correu bem: se a releitura falhar, só não há oferta
      }
      if (!mounted) return;
    }
    if (others.isNotEmpty) {
      final copy = await showDialog<bool>(
        context: context,
        builder: (_) => _CopyTareDialog(
          tare: draft.emptySpoolG,
          count: others.length,
          brand: draft.brand!,
        ),
      );
      if (!mounted) return;
      if (copy == true) {
        try {
          for (final f in others) {
            await repository.update(f.copyWith(emptySpoolG: draft.emptySpoolG));
          }
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Não foi possível guardar: $error")),
          );
        }
        ref.invalidate(filamentsProvider);
        if (!mounted) return;
      }
    }
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft();
    final problem = _problem(draft);
    final pricePerKg = draft.spoolWeightG > 0 && draft.paidPrice > 0
        ? _calc.filamentPricePerKg(draft)
        : 0.0;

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
                  widget.initial == null
                      ? "Novo filamento"
                      : "Editar filamento",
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
          // LayoutBuilder: quanto espaço tem o formulário. Com pouco, os campos
          // não podem ficar 4 lado a lado (no telemóvel ficavam com ~60 px e
          // não se percebia o que era cada um).
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final narrow = width < 560;

              final material = _text(
                _material,
                "Tipo",
                hint: "Ex.: PLA, PLA Silk, PETG, TPU",
              );
              final brand = _text(_brand, "Marca");
              final colorName = _text(_colorName, "Cor");
              final colorHex = _text(
                _colorHex,
                "Amostra",
                hint: "Ex.: #1F2937",
                prefix: CircleAvatar(
                  radius: 7,
                  backgroundColor: colorFromHex(_colorHex.text),
                ),
              );
              final weight = _number(_weight, "Peso do rolo", "g");
              final emptySpool = _number(
                _emptySpool,
                "Carretel vazio",
                "g",
                hint:
                    "Pesa um carretel vazio desta marca. Serve para acertar o stock.",
              );
              final listPrice = _number(
                _listPrice,
                "Preço normal",
                "€",
                hint: "O preço de tabela, sem promoção. Sem compras, é o que conta.",
              );

              final List<List<Widget>> rows;
              if (narrow) {
                // telemóvel: um campo por linha
                rows = [
                  [material],
                  [brand],
                  [colorName],
                  [colorHex],
                  [weight],
                  [emptySpool],
                  [listPrice],
                ];
              } else if (width < 900) {
                // iPad: dois por linha
                rows = [
                  [material, brand],
                  [colorName, colorHex],
                  [weight, emptySpool],
                  [listPrice],
                ];
              } else {
                // computador: quatro por linha
                rows = [
                  [material, brand, colorName, colorHex],
                  [weight, emptySpool, listPrice],
                ];
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, row) in rows.indexed) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _fieldRow(row),
                  ],
                  const SizedBox(height: 16),
                  _summary(draft, problem, pricePerKg, narrow),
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

  /// Uma linha de campos, todos com a mesma largura.
  Widget _fieldRow(List<Widget> fields) {
    if (fields.length == 1) return fields.first;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, field) in fields.indexed) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: field),
        ],
      ],
    );
  }

  /// O resumo (custo real e poupança, enquanto se escreve) e os botões.
  /// No telemóvel, os botões passam para uma linha própria, por baixo.
  Widget _summary(
    Filament draft,
    String? problem,
    double pricePerKg,
    bool narrow,
  ) {
    final cost = Wrap(
      spacing: 12,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Custo real "),
            Text(
              euroPer(pricePerKg, "kg"),
              style: AppTextStyles.mono.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        if (draft.discountPct > 0)
          _DiscountBadge(draft.discountPct, saved: true),
      ],
    );

    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(onPressed: widget.onClose, child: const Text("Cancelar")),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: _saving || problem != null ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.initial == null ? "Adicionar à lista" : "Guardar"),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.medium,
      ),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cost,
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: buttons),
              ],
            )
          : Row(
              children: [
                Expanded(child: cost),
                buttons,
              ],
            ),
    );
  }

  /// Um campo de texto.
  Widget _text(
    TextEditingController c,
    String label, {
    String? hint,
    Widget? prefix,
  }) {
    return TextField(
      controller: c,
      decoration: InputDecoration(
        labelText: label,
        helperText: hint,
        prefixIcon: prefix == null
            ? null
            : Padding(padding: const EdgeInsets.all(AppSpacing.md), child: prefix),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  /// Um campo de número, com a unidade à direita.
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
        suffixText: unit.isEmpty ? null : unit,
        helperText: hint,
      ),
      onChanged: (_) => setState(() {}),
    );
  }
}

/// A pergunta depois de gravar: usar a mesma tara nos outros filamentos da marca?
/// Devolve true se o Rui carregar em "Usar".
class _CopyTareDialog extends StatelessWidget {
  const _CopyTareDialog({
    required this.tare,
    required this.count,
    required this.brand,
  });

  final int tare;
  final int count;
  final String brand;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text("Usar $tare g nos outros $count filamentos $brand?"),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text("Agora não"),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text("Usar"),
        ),
      ],
    );
  }
}

/// A etiqueta verde com a percentagem poupada: "-30%" (ou "Poupaste 30%").
class _DiscountBadge extends StatelessWidget {
  const _DiscountBadge(this.pct, {this.saved = false});

  final double pct;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    const green = AppColors.success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.12),
        borderRadius: AppRadius.small,
      ),
      child: Text(
        saved
            ? "Poupaste ${pct.toStringAsFixed(0)}%"
            : "-${pct.toStringAsFixed(0)}%",
        style: const TextStyle(
          color: green,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
