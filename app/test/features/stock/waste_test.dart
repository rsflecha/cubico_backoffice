import 'package:cubico_backoffice/features/stock/domain/waste.dart';
import 'package:flutter_test/flutter_test.dart';

/// Gasto fora das encomendas (peça para casa, impressão falhada): as mesmas regras da API.
void main() {
  test("gramas e nota certas, dentro do stock: sem problema", () {
    expect(wasteProblem(grams: 160.9, note: "Suporte para casa", stockG: 1000), isNull);
    expect(wasteProblem(grams: 1000, note: "o resto", stockG: 1000), isNull, reason: "pode gastar o stock todo");
  });

  test("gramas 0 ou negativas: recusa", () {
    expect(wasteProblem(grams: 0, note: "x", stockG: 1000), "As gramas têm de ser maiores que zero.");
    expect(wasteProblem(grams: -5, note: "x", stockG: 1000), "As gramas têm de ser maiores que zero.");
  });

  test("sem nota: pede para que foi", () {
    expect(wasteProblem(grams: 10, note: "   ", stockG: 1000),
        "Escreve para que foi (ex.: peça para casa, impressão falhada).");
  });

  test("mais do que o stock: diz quanto há e manda acertar", () {
    expect(wasteProblem(grams: 1000.01, note: "x", stockG: 1000),
        "Só há 1000 g em stock deste filamento. Se gastaste mais, acerta o stock pesando.");
  });
}
