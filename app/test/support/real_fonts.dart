import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Carrega as fontes verdadeiras da app (Manrope, Poppins, JetBrains Mono) a partir de test/fonts/.
///
/// Sem isto, os testes desenham com a fonte de testes do Flutter, onde cada letra é um quadrado
/// da largura do tamanho da letra: os textos saem muito mais largos do que na app e o varrimento
/// acusa transbordos que não existem.
///
/// O google_fonts procura cada estilo por um nome "Família_peso": "Poppins_regular", "Poppins_600"…
/// e NÃO cai no nome simples da família (medido: a fonte de testes ganha). Por isso regista-se cada
/// peso com esse nome exato. A Manrope e a JetBrains Mono são variáveis (um ficheiro para todos os
/// pesos): servem para todos os nomes, mas podem não engrossar no negrito — larguras aproximadas.
Future<void> loadRealFonts() async {
  // o ficheiro que serve a cada peso (100 a 900)
  String poppins(int w) => w <= 400
      ? "Poppins-Regular.ttf"
      : w == 500
          ? "Poppins-Medium.ttf"
          : w == 600
              ? "Poppins-SemiBold.ttf"
              : "Poppins-Bold.ttf";
  final families = <String, String Function(int)>{
    "Poppins": poppins,
    "Manrope": (_) => "Manrope-Variable.ttf",
    "JetBrainsMono": (_) => "JetBrainsMono-Variable.ttf",
  };
  for (final family in families.entries) {
    for (var w = 100; w <= 900; w += 100) {
      // o google_fonts chama "regular" ao 400
      final loader = FontLoader("${family.key}_${w == 400 ? "regular" : w}");
      final bytes = File("test/fonts/${family.value(w)}").readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  }
  // sem rede nos testes: não tentar ir buscar à internet (cai logo nas fontes carregadas acima)
  GoogleFonts.config.allowRuntimeFetching = false;
}
