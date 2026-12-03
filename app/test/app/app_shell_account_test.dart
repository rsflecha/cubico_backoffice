import 'package:cubico_backoffice/app/shell/app_shell.dart';
import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../support/real_fonts.dart';

/// A conta no fundo do menu lateral (tablet deitado e PC), FORA do modo demo: aí aparece
/// também o botão «Mudar palavra-passe», e o «Administrador» partia-se em duas linhas
/// (o varrimento do responsivo corre em modo demo e não o via).

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui Santos", email: "rui@teste.pt", role: UserRole.admin);
}

Future<void> _open(WidgetTester tester, Size size, {double textScale = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final router = GoRouter(
    initialLocation: "/b0",
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          // os 8 ramos da app (o menu salta para o 7, o Stock)
          for (var i = 0; i < 8; i++)
            StatefulShellBranch(routes: [GoRoute(path: "/b$i", builder: (context, state) => Text("ramo $i"))]),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(ProviderScope(
    overrides: [sessionProvider.overrideWith(_Admin.new)], // modo demo desligado (o de origem)
    child: MaterialApp.router(theme: buildTheme(), routerConfig: router),
  ));
  await tester.pumpAndSettle();
}

/// O texto cabe inteiro: nem passa para a 2.ª linha nem fica cortado com reticências.
bool _fitsWhole(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
  return !paragraph.didExceedMaxLines && paragraph.size.height < paragraph.text.style!.fontSize! * 2.5;
}

void main() {
  setUpAll(loadRealFonts);

  const sizes = {
    "tablet Android deitado 1280×800": Size(1280, 800),
    "iPad deitado 1024×768": Size(1024, 768),
    "portátil 1366×768": Size(1366, 768),
  };
  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets("menu lateral · $name: o papel e o nome numa linha, os botões à vista", (tester) async {
      await _open(tester, size);
      expect(find.byTooltip("Mudar palavra-passe"), findsOneWidget); // fora do modo demo
      expect(find.byTooltip("Terminar sessão"), findsOneWidget);
      expect(_fitsWhole(tester, "Administrador"), isTrue);
      expect(_fitsWhole(tester, "Rui Santos"), isTrue);
      // decisão do Rui (2026-12-03): tudo numa linha, os botões ao lado do nome e não por baixo
      final top = tester.getTopLeft(find.text("Rui Santos")).dy;
      final bottom = tester.getBottomLeft(find.text("Administrador")).dy;
      for (final tip in ["Mudar palavra-passe", "Terminar sessão"]) {
        final y = tester.getCenter(find.byTooltip(tip)).dy;
        expect(y, inInclusiveRange(top, bottom), reason: "«$tip» fora da linha da conta");
      }
    });
  }

  // os estilos dos menus SUBSTITUEM os do tema (não se juntam): sem a família caíam
  // na letra do sistema em vez da Manrope do design system
  testWidgets("barra estreita (tablet ao alto): etiquetas na Manrope", (tester) async {
    await _open(tester, const Size(800, 1280));
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.selectedLabelTextStyle!.fontFamily, startsWith("Manrope"));
    expect(rail.unselectedLabelTextStyle!.fontFamily, startsWith("Manrope"));
  });

  testWidgets("menu de baixo (telemóvel): etiquetas na Manrope", (tester) async {
    await _open(tester, const Size(390, 844));
    final theme = NavigationBarTheme.of(tester.element(find.byType(NavigationBar)));
    expect(theme.labelTextStyle!.resolve({})!.fontFamily, startsWith("Manrope"));
  });

  testWidgets("menu lateral · letra a 200 %: nada transborda", (tester) async {
    await _open(tester, const Size(1366, 768), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip("Terminar sessão"), findsOneWidget);
  });
}
