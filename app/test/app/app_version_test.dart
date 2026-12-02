import 'dart:io';

import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/features/settings/presentation/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/real_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized(); // o google_fonts precisa dele
  setUpAll(loadRealFonts); // sem rede nos testes

  // as v0.3.2 e v0.3.3 saíram a dizer «Versão 0.3.1» nas Definições (número escrito à mão)
  test("a versão das Definições é a do pubspec.yaml", () {
    final line = File("pubspec.yaml").readAsLinesSync().firstWhere((l) => l.startsWith("version:"));
    final version = line.split(":")[1].trim().split("+").first;
    expect(appVersion, version);
  });

  // os botões de escolha (7/14/30 dias, Estado do produto…) substituem o estilo do tema:
  // sem a família caíam na letra do sistema em vez da Manrope
  test("os botões de escolha usam a Manrope", () {
    final style = buildTheme().segmentedButtonTheme.style!.textStyle!.resolve({})!;
    expect(style.fontFamily, startsWith("Manrope"));
  });
}
