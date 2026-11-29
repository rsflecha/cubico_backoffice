import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/api/api_exception.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/costs/domain/component.dart';
import 'package:cubico_backoffice/features/costs/domain/filament.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/purchases/domain/supplier_purchase.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_providers.dart';
import 'package:cubico_backoffice/features/stock/presentation/stock_providers.dart';
import 'package:cubico_backoffice/features/stock/presentation/stock_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Abre a janela de registar (purchase == null) ou de editar/apagar uma compra.
/// Devolve true se gravou ou apagou.
Future<bool?> showPurchaseFormDialog(BuildContext context, {SupplierPurchase? purchase}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false, // tocar fora a meio de «Gravar» perdia o refresh e convidava a lançar a compra duas vezes
    builder: (_) => PurchaseFormDialog(purchase: purchase),
  );
}

/// dd/mm/aaaa.
String purchaseDateText(DateTime d) {
  String two(int n) => n.toString().padLeft(2, "0");
  return "${two(d.day)}/${two(d.month)}/${d.year}";
}

/// O que uma linha do formulário tem escrito (cada uma é dona dos seus controllers).
class _LineDraft {
  _LineDraft({
    this.id,
    this.kind = PurchaseLineKind.filament,
    this.filamentId,
    this.componentId,
    String description = "",
    String quantity = "",
    String price = "",
  }) : description = TextEditingController(text: description),
       quantity = TextEditingController(text: quantity),
       price = TextEditingController(text: price);

  final int? id;
  PurchaseLineKind kind;
  int? filamentId;
  int? componentId;
  final TextEditingController description;
  final TextEditingController quantity;
  final TextEditingController price;

  void dispose() {
    description.dispose();
    quantity.dispose();
    price.dispose();
  }

  /// A quantidade só vale se for um número inteiro.
  int? get quantityValue => int.tryParse(quantity.text.trim());

  /// O preço escrito; null se não for um número.
  double? get priceValue => double.tryParse(price.text.trim().replaceAll(",", "."));
}

/// Uma compra a um fornecedor: cabeçalho (fornecedor, data, portes, nota) e linhas.
/// As contas aqui são só pré-visualização; a API refaz as contas e valida tudo.
class PurchaseFormDialog extends ConsumerStatefulWidget {
  const PurchaseFormDialog({super.key, this.purchase});

  final SupplierPurchase? purchase; // null = nova

  @override
  ConsumerState<PurchaseFormDialog> createState() => _PurchaseFormDialogState();
}

class _PurchaseFormDialogState extends ConsumerState<PurchaseFormDialog> {
  final _supplier = TextEditingController();
  final _supplierFocus = FocusNode();
  final _dateText = TextEditingController();
  final _shipping = TextEditingController();
  final _discount = TextEditingController();
  final _note = TextEditingController();
  late DateTime _date;
  final List<_LineDraft> _lines = [];
  var _saving = false;
  String? _error;

  bool get _editing => widget.purchase != null;

  @override
  void initState() {
    super.initState();
    final p = widget.purchase;
    final now = DateTime.now();
    _date = p?.purchaseDate ?? DateTime(now.year, now.month, now.day);
    _dateText.text = purchaseDateText(_date);
    if (p == null) {
      _lines.add(_LineDraft());
    } else {
      _supplier.text = p.supplier;
      _shipping.text = p.shippingCost == 0 ? "" : decimalField(p.shippingCost);
      _discount.text = p.discount == 0 ? "" : decimalField(p.discount);
      _note.text = p.note ?? "";
      for (final l in p.lines) {
        _lines.add(
          _LineDraft(
            id: l.id,
            kind: l.kind,
            filamentId: l.filamentId,
            componentId: l.componentId,
            description: l.description ?? "",
            quantity: "${l.quantity}",
            price: decimalField(l.unitPrice),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _supplier.dispose();
    _supplierFocus.dispose();
    _dateText.dispose();
    _shipping.dispose();
    _discount.dispose();
    _note.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  /// Os portes escritos; null se não for um número (vazio conta como 0).
  double? get _shippingValue {
    final text = _shipping.text.trim().replaceAll(",", ".");
    return text.isEmpty ? 0 : double.tryParse(text);
  }

  /// O desconto escrito; null se não for um número (vazio conta como 0).
  double? get _discountValue {
    final text = _discount.text.trim().replaceAll(",", ".");
    return text.isEmpty ? 0 : double.tryParse(text);
  }

  /// Soma das linhas + portes, antes do desconto.
  double get _gross {
    var sum = _shippingValue ?? 0;
    for (final l in _lines) {
      sum += (l.quantityValue ?? 0) * (l.priceValue ?? 0);
    }
    return sum;
  }

  /// O total a mostrar ao vivo: linhas + portes − desconto.
  double get _total => _gross - (_discountValue ?? 0);

  /// O primeiro problema, com as MESMAS mensagens da API (`cleanSupplierPurchase`); null se estiver bem.
  String? _problem() {
    final supplier = _supplier.text.trim();
    if (supplier.isEmpty || supplier.length > 80) return "O fornecedor tem de ter entre 1 e 80 caracteres.";
    final now = DateTime.now();
    if (_date.isAfter(DateTime(now.year, now.month, now.day))) return "A data da compra não pode ser no futuro.";
    final shipping = _shippingValue;
    if (shipping == null) return "Os portes têm de ser um número.";
    if (shipping < 0) return "Os portes não podem ser negativos.";
    if (shipping > 99999999.99) return "Os portes são demasiado grandes.";
    if (_note.text.trim().length > 255) return "A nota não pode ter mais de 255 caracteres.";
    if (_lines.isEmpty) return "A compra precisa de pelo menos uma linha.";
    if (_lines.length > 50) return "Uma compra não pode ter mais de 50 linhas.";
    for (final l in _lines) {
      final qty = l.quantityValue;
      if (qty == null) return "A quantidade tem de ser um número inteiro.";
      if (l.kind == PurchaseLineKind.filament) {
        if (qty < 1 || qty > 255) return "O número de rolos tem de estar entre 1 e 255.";
      } else if (qty < 1 || qty > 65535) {
        return "A quantidade tem de estar entre 1 e 65535.";
      }
      final price = l.priceValue;
      if (price == null || price <= 0) return "O preço tem de ser maior que zero.";
      if (price > 99999999.99) return "O preço é demasiado grande.";
      if (l.description.text.trim().length > 120) return "A descrição não pode ter mais de 120 caracteres.";
      switch (l.kind) {
        case PurchaseLineKind.filament:
          if (l.filamentId == null) return "Esse filamento não existe.";
        case PurchaseLineKind.component:
          if (l.componentId == null) return "Esse componente não existe.";
        case PurchaseLineKind.other:
          if (l.description.text.trim().isEmpty) return "A linha \"outro\" precisa de uma descrição.";
      }
    }
    final discount = _discountValue;
    if (discount == null) return "O desconto tem de ser um número.";
    if (discount < 0) return "O desconto não pode ser negativo.";
    // em cêntimos: 0,1 + 0,2 não dá exatamente 0,3 em double
    if ((discount * 100).round() > (_gross * 100).round()) return "O desconto não pode ser maior que o total da compra.";
    return null;
  }

  /// O rascunho que se manda gravar (o id e o total são ignorados na criação).
  SupplierPurchase _draft() {
    final note = _note.text.trim();
    return SupplierPurchase(
      id: widget.purchase?.id ?? 0,
      supplier: _supplier.text.trim(),
      purchaseDate: _date,
      shippingCost: _shippingValue ?? 0,
      discount: _discountValue ?? 0,
      note: note.isEmpty ? null : note,
      total: 0,
      lines: [
        for (final l in _lines)
          SupplierPurchaseLine(
            id: l.id,
            kind: l.kind,
            filamentId: l.kind == PurchaseLineKind.filament ? l.filamentId : null,
            componentId: l.kind == PurchaseLineKind.component ? l.componentId : null,
            // só as linhas "outro" levam descrição
            description: l.kind == PurchaseLineKind.other && l.description.text.trim().isNotEmpty
                ? l.description.text.trim()
                : null,
            quantity: l.quantityValue ?? 0,
            unitPrice: l.priceValue ?? 0,
          ),
      ],
    );
  }

  /// Gramas de cada filamento numa compra: rolos × peso do rolo.
  Map<int, double> _gramsByFilament(SupplierPurchase p, List<Filament> filaments) {
    final result = <int, double>{};
    for (final l in p.lines) {
      final id = l.filamentId;
      if (l.kind != PurchaseLineKind.filament || id == null) continue;
      final spool = filaments.where((f) => f.id == id).firstOrNull?.spoolWeightG ?? 1000;
      result[id] = (result[id] ?? 0) + l.quantity * spool;
    }
    return result;
  }

  /// As frases de aviso "O stock de X muda ±N g" para cada filamento cujas gramas mudam.
  /// [after] vazio = a compra desaparece.
  List<String> _stockWarnings(Map<int, double> before, Map<int, double> after, List<Filament> filaments) {
    final warnings = <String>[];
    for (final id in {...before.keys, ...after.keys}) {
      final diff = roundGrams((after[id] ?? 0) - (before[id] ?? 0));
      if (diff == 0) continue;
      final name = filaments.where((f) => f.id == id).firstOrNull?.displayName ?? "filamento $id";
      final sign = diff > 0 ? "+" : "−";
      warnings.add(
        "O stock de $name muda $sign${gramsText(diff.abs())}. "
        "Se já pesaste depois desta compra, faz um acerto novo.",
      );
    }
    return warnings;
  }

  /// Depois de gravar ou apagar, tudo o que mostra compras, stock, filamentos ou componentes recarrega.
  /// Recebe o container guardado ANTES do await: corre mesmo que a janela já não exista.
  static void _refresh(ProviderContainer container) {
    container.invalidate(supplierPurchasesProvider);
    container.invalidate(investmentSummaryProvider);
    container.invalidate(filamentsProvider);
    container.invalidate(componentsProvider);
    container.invalidate(filamentStockProvider);
    container.invalidate(filamentMovementsProvider);
  }

  Future<bool> _confirm(String title, List<String> lines, String yes) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(lines.join("\n\n"))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Voltar")),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _save() async {
    if (_saving) return;
    final container = ProviderScope.containerOf(context, listen: false);
    final problem = _problem();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final draft = _draft();
      if (_editing) {
        // se as gramas de algum filamento mudam, avisa antes de gravar
        final filaments = await ref.read(filamentsProvider.future);
        if (!mounted) return;
        final warnings = _stockWarnings(
          _gramsByFilament(widget.purchase!, filaments),
          _gramsByFilament(draft, filaments),
          filaments,
        );
        if (warnings.isNotEmpty) {
          final go = await _confirm("O stock vai mudar", warnings, "Continuar");
          if (!mounted) return;
          if (!go) {
            setState(() => _saving = false);
            return;
          }
        }
      }
      final repository = ref.read(purchaseRepositoryProvider);
      if (_editing) {
        await repository.updatePurchase(draft);
      } else {
        await repository.createPurchase(draft);
      }
      _refresh(container);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      _fail(e.message);
    } on StateError catch (e) {
      _fail(e.message); // o modo demo avisa assim
    } catch (_) {
      _fail("Não foi possível gravar a compra.");
    }
  }

  Future<void> _delete() async {
    if (_saving) return;
    final p = widget.purchase!;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final filaments = await ref.read(filamentsProvider.future);
      if (!mounted) return;
      final go = await _confirm(
        "Apagar esta compra?",
        [
          "A compra a ${p.supplier} de ${purchaseDateText(p.purchaseDate)} (${euro(p.total)}) deixa de existir. "
              "Não se pode desfazer.",
          ..._stockWarnings(_gramsByFilament(p, filaments), const {}, filaments),
        ],
        "Apagar",
      );
      if (!mounted) return;
      if (!go) {
        setState(() => _saving = false);
        return;
      }
      await ref.read(purchaseRepositoryProvider).deletePurchase(p.id);
      _refresh(container);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      _fail(e.message);
    } on StateError catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail("Não foi possível apagar a compra.");
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = message;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day), // o futuro não
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked;
      _dateText.text = purchaseDateText(picked);
    });
  }

  @override
  Widget build(BuildContext context) {
    final filaments = ref.watch(filamentsProvider).value ?? const <Filament>[];
    final components = ref.watch(componentsProvider).value ?? const <Component>[];
    final names = ref.watch(supplierNamesProvider);
    final errorColor = Theme.of(context).colorScheme.error;

    return AlertDialog(
      title: Text(_editing ? "Editar compra" : "Registar compra"),
      scrollable: true,
      content: SizedBox(
        width: 560,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RawAutocomplete<String>(
              textEditingController: _supplier,
              focusNode: _supplierFocus,
              optionsBuilder: (value) {
                final q = value.text.trim().toLowerCase();
                return names.where((n) => n.toLowerCase().contains(q) && n.toLowerCase() != q);
              },
              fieldViewBuilder: (context, controller, focus, onSubmit) => TextField(
                controller: controller,
                focusNode: focus,
                decoration: const InputDecoration(labelText: "Fornecedor"),
                onChanged: (_) => setState(() {}),
              ),
              optionsViewBuilder: (context, onSelected, options) => Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 4,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200, maxWidth: 360),
                    child: ListView(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      children: [
                        for (final o in options) ListTile(dense: true, title: Text(o), onTap: () => onSelected(o)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _dateText,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: const InputDecoration(
                      labelText: "Data",
                      suffixIcon: Icon(Icons.calendar_today, size: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _shipping,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: "Portes", suffixText: "€"),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // o desconto do vendedor na compra toda: só baixa o total, os preços por rolo ficam
            TextField(
              controller: _discount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: "Desconto",
                suffixText: "€",
                helperText: "Só baixa o total da compra; o preço de cada rolo fica como está.",
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: "Nota"),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Text("Linhas", style: Theme.of(context).textTheme.titleSmall),
            for (final (i, line) in _lines.indexed) _lineCard(i, line, filaments, components),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => _lines.add(_LineDraft())),
                icon: const Icon(Icons.add),
                label: const Text("Adicionar linha"),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "Total: ${euro(_total)}",
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: errorColor)),
            ],
          ],
        ),
      ),
      actions: [
        if (_editing)
          TextButton(
            onPressed: _saving ? null : _delete,
            style: TextButton.styleFrom(foregroundColor: errorColor),
            child: const Text("Apagar compra"),
          ),
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text("Cancelar")),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text("Gravar"),
        ),
      ],
    );
  }

  /// Uma linha da compra: tipo, o que é, quantidade e preço.
  Widget _lineCard(int i, _LineDraft line, List<Filament> filaments, List<Component> components) {
    final (qtyLabel, priceLabel) = switch (line.kind) {
      PurchaseLineKind.filament => ("Rolos", "Preço por rolo"),
      PurchaseLineKind.component => ("Packs", "Preço por pack"),
      PurchaseLineKind.other => ("Quantidade", "Preço unitário"),
    };

    return Card(
      key: ObjectKey(line),
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<PurchaseLineKind>(
                    initialValue: line.kind,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: "Tipo"),
                    items: const [
                      DropdownMenuItem(value: PurchaseLineKind.filament, child: Text("Filamento")),
                      DropdownMenuItem(
                        value: PurchaseLineKind.component,
                        child: Text("Embalagem ou componente", overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: PurchaseLineKind.other,
                        child: Text("Equipamento ou outro", overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    onChanged: (k) => setState(() => line.kind = k ?? line.kind),
                  ),
                ),
                IconButton(
                  tooltip: "Tirar linha",
                  onPressed: () => setState(() => _lines.removeAt(i).dispose()),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (line.kind == PurchaseLineKind.filament)
              DropdownButtonFormField<int>(
                key: ValueKey("line-$i-filament"),
                initialValue: filaments.any((f) => f.id == line.filamentId) ? line.filamentId : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: "Filamento"),
                items: [
                  for (final f in filaments)
                    DropdownMenuItem(value: f.id, child: Text(filamentLabel(f), overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (id) => setState(() => line.filamentId = id),
              )
            else if (line.kind == PurchaseLineKind.component)
              DropdownButtonFormField<int>(
                key: ValueKey("line-$i-component"),
                initialValue: components.any((c) => c.id == line.componentId) ? line.componentId : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: "Componente"),
                items: [
                  for (final c in components)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text(
                        c.sizeLabel == null ? c.name : "${c.name} · ${c.sizeLabel}",
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (id) => setState(() => line.componentId = id),
              )
            else
              TextField(
                controller: line.description,
                decoration: const InputDecoration(labelText: "Descrição"),
                onChanged: (_) => setState(() {}),
              ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: line.quantity,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: qtyLabel),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: line.price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: priceLabel, suffixText: "€"),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
