import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// O design system «Oficina da marca» só funciona se os ecrãs usarem os nomes do tema.
/// Este teste lê o código dos ecrãs e falha se aparecer uma cor ou um canto «à mão».
/// Exceções: o próprio tema (`app/theme.dart`) e as cores que vêm dos dados (`core/colors.dart`).

const _allowed = {"lib/app/theme.dart", "lib/core/colors.dart"};

List<File> _dartFiles() => Directory("lib")
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith(".dart"))
    .where((f) => !_allowed.contains(f.path.replaceAll(r"\", "/")))
    .toList();

/// As linhas (ficheiro:linha) onde o padrão aparece.
List<String> _find(RegExp pattern) => [
  for (final f in _dartFiles())
    for (final (i, line) in f.readAsLinesSync().indexed)
      if (pattern.hasMatch(line)) "${f.path.replaceAll(r"\", "/")}:${i + 1}",
];

void main() {
  test("nenhum ecrã usa Color(0x…): as cores estão no AppColors", () {
    expect(_find(RegExp(r"Color\(0x")), isEmpty);
  });

  test("nenhum ecrã usa BorderRadius.circular(<número>): os cantos estão no AppRadius", () {
    expect(_find(RegExp(r"(BorderRadius|Radius)\.circular\(\d")), isEmpty);
  });
}
