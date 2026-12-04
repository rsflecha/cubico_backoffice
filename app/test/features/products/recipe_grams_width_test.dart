import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/products/domain/variant.dart';
import 'package:cubico_backoffice/features/products/presentation/widgets/cost_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/real_fonts.dart';

/// Cores fixas (suporte F1): cada cor da receita tem o seu campo de gramas, com largura fixa.
/// Com 96 px, «160,90» não cabia (53,9 px de espaço para 60,6 px de texto) e o início ficava
/// escondido. O campo tem de mostrar o número inteiro, com décimas, no telemóvel e no PC.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

void main() {
  setUpAll(loadRealFonts);

  for (final width in [360.0, 900.0]) {
    testWidgets("receita: «1234,56» cabe inteiro no campo de gramas ($width px)", (tester) async {
      tester.view.physicalSize = Size(width, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const variant = Variant(id: 1, productId: 1, name: "", sku: "CD3-SUP-01", salePrice: 20,
          weightG: 161, filaments: [VariantFilament(filamentId: 1, grams: 160.9)]);
      await tester.pumpWidget(ProviderScope(
        overrides: [demoModeProvider.overrideWith(_Demo.new)],
        child: MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(child: CostCard(variant: variant, fixedColors: true)),
          ),
        ),
      ));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      final field = find.descendant(
          of: find.widgetWithText(TextField, "Gramas"), matching: find.byType(EditableText));
      expect(field, findsOneWidget);
      // 4 algarismos e 2 décimas: a maior peça que faz sentido na A1
      final painter = TextPainter(
        text: TextSpan(text: "1234,56", style: tester.widget<EditableText>(field).style),
        textDirection: TextDirection.ltr,
      )..layout();
      expect(tester.getSize(field).width, greaterThanOrEqualTo(painter.width),
          reason: "o número fica cortado no campo");
    });
  }
}
