import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/features/dashboard/presentation/sales_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/real_fonts.dart';

/// 2026-12-03: no PC (1920 px), «14 dias» e «30 dias» do seletor do gráfico partiam-se em
/// duas linhas e ficavam cortados (fotografia do Rui). Cada rótulo tem de caber numa linha.
void main() {
  setUpAll(loadRealFonts);

  for (final width in [1920.0, 1280.0, 390.0]) {
    testWidgets("${width.toInt()} px: os rótulos 7/14/30 dias cabem numa linha", (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(body: SingleChildScrollView(child: SalesChart(orders: []))),
      ));
      await tester.pumpAndSettle();
      final oneLine = tester.getSize(find.text("7 dias")).height;
      for (final label in ["7 dias", "14 dias", "30 dias"]) {
        final size = tester.getSize(find.text(label));
        expect(size.height, oneLine, reason: "«$label» partido em mais de uma linha");
        expect(size.height, lessThan(30), reason: "«$label» com ${size.height} px de altura");
      }
    });
  }
}
