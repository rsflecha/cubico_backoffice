import 'dart:math';

import 'package:cubico_backoffice/app/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Contraste das cores do tema «Oficina da marca» (WCAG AA):
/// texto ≥ 4,5:1; contornos e indicadores que dão informação ≥ 3:1.
/// Os fundos são as cores com nome do `AppColors` (o creme da página e o branco dos cartões).

double _luminance(Color c) {
  double channel(double v) => v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  const lightBackgrounds = {
    "fundo (creme)": AppColors.background,
    "cartões (branco)": AppColors.surface,
    "zonas secundárias": AppColors.surfaceMuted,
    "item selecionado": AppColors.goldSurface,
  };

  const textColors = {
    "ink": AppColors.ink,
    "textMuted": AppColors.textMuted,
    "goldText": AppColors.goldText,
    "danger": AppColors.danger,
    "success": AppColors.success,
    "warning": AppColors.warning,
  };

  test("as cores de texto lêem-se em todos os fundos claros", () {
    textColors.forEach((name, color) {
      lightBackgrounds.forEach((bgName, bg) {
        expect(contrast(color, bg), greaterThanOrEqualTo(4.5), reason: "$name em $bgName");
      });
    });
  });

  test("o dourado da marca é só preenchimento: o texto por cima é ink", () {
    expect(contrast(AppColors.ink, AppColors.gold), greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.onInk, AppColors.ink), greaterThanOrEqualTo(4.5), reason: "botão principal");
    // a razão de o dourado nunca ser texto nem contorno sobre fundo claro
    expect(contrast(AppColors.gold, AppColors.background), lessThan(3));
  });

  test("os contornos dos campos e o foco vêem-se (≥ 3:1)", () {
    expect(contrast(AppColors.fieldBorder, AppColors.surface), greaterThanOrEqualTo(3));
    expect(contrast(AppColors.ink, AppColors.surface), greaterThanOrEqualTo(3));
  });

  test("as etiquetas de estado lêem-se sobre o próprio fundo (a mesma cor a 12 %)", () {
    const status = [
      AppColors.statusPending,
      AppColors.statusInProduction,
      AppColors.statusReady,
      AppColors.statusShipped,
      AppColors.statusDelivered,
      AppColors.statusCancelled,
    ];
    for (final color in status) {
      for (final bg in [AppColors.surface, AppColors.background]) {
        final badge = Color.alphaBlend(color.withValues(alpha: 0.12), bg);
        expect(contrast(color, badge), greaterThanOrEqualTo(4.5), reason: color.toARGB32().toRadixString(16));
      }
    }
  });

  test("a barra lateral e a caixa escura do gráfico lêem-se no fundo escuro", () {
    for (final dark in [AppColors.sidebar, AppColors.sidebarSelected, AppColors.ink]) {
      expect(contrast(AppColors.sidebarText, dark), greaterThanOrEqualTo(4.5));
      expect(contrast(AppColors.sidebarAccent, dark), greaterThanOrEqualTo(4.5));
      expect(contrast(AppColors.successOnDark, dark), greaterThanOrEqualTo(4.5));
      expect(contrast(AppColors.onInk, dark), greaterThanOrEqualTo(4.5));
    }
  });
}
