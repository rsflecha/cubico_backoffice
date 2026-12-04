import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/api/api_exception.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/costs/domain/filament.dart';
import 'package:cubico_backoffice/features/stock/domain/waste.dart';
import 'package:cubico_backoffice/features/stock/presentation/stock_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Abre a janela de registar um gasto fora das encomendas.
Future<bool?> showWasteDialog(
  BuildContext context, {
  required Filament filament,
  required double currentStockG,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => WasteDialog(filament: filament, currentStockG: currentStockG),
  );
}

/// Gasto fora das encomendas (uma peça para casa, uma impressão falhada): gramas e para que foi.
/// O stock desce já; o desperdício do cartão «Investimento e retorno» sobe o mesmo.
class WasteDialog extends ConsumerStatefulWidget {
  const WasteDialog({super.key, required this.filament, required this.currentStockG});

  final Filament filament;
  final double currentStockG;

  @override
  ConsumerState<WasteDialog> createState() => _WasteDialogState();
}

class _WasteDialogState extends ConsumerState<WasteDialog> {
  final _grams = TextEditingController();
  final _note = TextEditingController();
  var _saving = false;
  String? _saveError;

  @override
  void dispose() {
    _grams.dispose();
    _note.dispose();
    super.dispose();
  }

  double get _gramsValue => roundGrams(parseDecimal(_grams.text));

  /// Com o campo das gramas vazio ainda não se mostra erro: só o botão fica desligado.
  String? get _problem => wasteProblem(grams: _gramsValue, note: _note.text, stockG: widget.currentStockG);

  Future<void> _save() async {
    if (_saving || _problem != null) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await ref.read(stockRepositoryProvider).recordWaste(
            widget.filament.id,
            grams: _gramsValue,
            note: _note.text.trim(),
          );
      ref.invalidate(filamentStockProvider);
      ref.invalidate(filamentMovementsProvider(widget.filament.id));
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      _fail(e.message);
    } on StateError catch (e) {
      _fail(e.message); // o modo demo avisa assim
    } catch (_) {
      _fail("Não foi possível gravar o gasto.");
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saveError = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final problem = _problem;
    final error = Theme.of(context).colorScheme.error;
    // os erros só aparecem depois de escrever as gramas (ao abrir, a janela não grita)
    final showProblem = problem != null && _grams.text.trim().isNotEmpty && _note.text.trim().isNotEmpty;
    final left = roundGrams(widget.currentStockG - _gramsValue);

    return AlertDialog(
      title: const Text("Registar gasto"),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Em stock agora: ${gramsText(widget.currentStockG)}"),
              const SizedBox(height: AppSpacing.sm),
              Text(
                "Filamento gasto fora das encomendas: uma peça para casa, uma impressão falhada… "
                "Conta como desperdício.",
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _grams,
                autofocus: true,
                style: AppTextStyles.mono,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: "Gramas gastas", suffixText: "g"),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                maxLength: 255,
                decoration: const InputDecoration(labelText: "Para que foi", hintText: "Suporte para casa"),
                onChanged: (_) => setState(() {}),
              ),
              if (problem == null) Text("Fica em stock: ${gramsText(left)}", style: const TextStyle(fontWeight: FontWeight.w600)),
              if (showProblem) Text(problem, style: TextStyle(color: error)),
              if (_saveError != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(_saveError!, style: TextStyle(color: error)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text("Cancelar")),
        FilledButton(onPressed: (_saving || problem != null) ? null : _save, child: const Text("Gravar")),
      ],
    );
  }
}
