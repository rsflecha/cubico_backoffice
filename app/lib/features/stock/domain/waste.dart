import 'package:cubico_backoffice/core/formatting.dart';

// Gasto fora das encomendas (uma peça para casa, uma impressão falhada): o stock desce já e o
// desperdício do cartão «Investimento e retorno» sobe o mesmo. A API refaz estas contas.

/// O que está mal no gasto, ou null se estiver bem. Mesmas regras e palavras da API (src/stock.php).
String? wasteProblem({required double grams, required String note, required double stockG}) {
  final g = roundGrams(grams);
  if (g <= 0) return "As gramas têm de ser maiores que zero.";
  if (note.trim().isEmpty) return "Escreve para que foi (ex.: peça para casa, impressão falhada).";
  final stock = roundGrams(stockG);
  if (g > stock) {
    // como a API: ponto decimal e sem zeros a mais ("1000", "839.1")
    final text = stock.toStringAsFixed(2).replaceFirst(RegExp(r"\.?0+$"), "");
    return "Só há $text g em stock deste filamento. Se gastaste mais, acerta o stock pesando.";
  }
  return null;
}
