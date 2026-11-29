import 'dart:math';

import 'package:cubico_backoffice/app/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Contraste das cores de texto do tema (WCAG AA: pelo menos 4,5:1).
/// Não usa o buildTheme() (esse carrega as letras do Google Fonts): reconstrói
/// o mesmo esquema de cores, que é de onde vem a cor dos cartões.

double _luminance(Color c) {
  double channel(double v) => v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.orange,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  );
  final card = scheme.surfaceContainerLow; // a cor dos cartões no Material 3

  const textColors = {
    "danger": AppColors.danger,
    "success": AppColors.success,
    "warning": AppColors.warning,
    "textMuted": AppColors.textMuted,
    "orange": AppColors.orange,
  };

  test("as cores de texto lêem-se no fundo e nos cartões", () {
    textColors.forEach((name, color) {
      expect(contrast(color, AppColors.background), greaterThanOrEqualTo(4.5), reason: "$name no fundo");
      expect(contrast(color, card), greaterThanOrEqualTo(4.5), reason: "$name nos cartões");
    });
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
      final badge = Color.alphaBlend(color.withValues(alpha: 0.12), card);
      expect(contrast(color, badge), greaterThanOrEqualTo(4.5), reason: color.toARGB32().toRadixString(16));
    }
  });

  test("o texto da barra lateral lê-se no fundo escuro", () {
    expect(contrast(AppColors.sidebarText, AppColors.black), greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.successOnDark, AppColors.black), greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.orangeOnDark, AppColors.black), greaterThanOrEqualTo(4.5));
  });
}
