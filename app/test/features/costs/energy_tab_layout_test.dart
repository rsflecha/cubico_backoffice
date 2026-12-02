import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/costs/presentation/tabs/energy_tab.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/real_fonts.dart';

/// No tablet ao alto, os 3 campos lado a lado ficavam com ~120 px e o rótulo
/// «Horas de impressão por ano» saía cortado com reticências.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui", email: "rui@teste.pt", role: UserRole.admin);
}

void main() {
  setUpAll(loadRealFonts);

  for (final width in [720.0, 1040.0]) {
    testWidgets("${width.toInt()} px: os rótulos dos campos da impressora cabem inteiros", (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [demoModeProvider.overrideWith(_Demo.new), sessionProvider.overrideWith(_Admin.new)],
        child: const MaterialApp(home: Scaffold(body: EnergyTab())),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      for (final label in ["Horas de impressão por ano", "Manutenção por ano", "Vida útil estimada"]) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
        expect(paragraph.didExceedMaxLines, isFalse, reason: "«$label» cortado");
      }
    });
  }
}
