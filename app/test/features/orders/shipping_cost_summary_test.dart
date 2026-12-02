import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/orders/presentation/create_order_screen.dart';
import 'package:cubico_backoffice/features/orders/presentation/widgets/product_picker_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// A 1012 e a 1013 (2026-12-02) foram criadas com «Envio CTT» e portes cobrados a 0 €:
/// o envio pelos CTT saiu do lucro sem se ver (só uma nota pequena por baixo do lucro).
/// O resumo tem de o mostrar numa linha própria.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui", email: "rui@teste.pt", role: UserRole.admin);
}

Future<void> _openWithOneItem(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(routes: [GoRoute(path: "/", builder: (_, _) => const CreateOrderScreen())]);
  await tester.pumpWidget(ProviderScope(
    overrides: [demoModeProvider.overrideWith(_Demo.new), sessionProvider.overrideWith(_Admin.new)],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.pump(const Duration(seconds: 2));
  await tester.tap(find.text("Adicionar produto do catálogo"));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: find.byType(ProductPickerDialog), matching: find.text("Suporte de auscultadores")));
  await tester.pumpAndSettle();
  await tester.tap(find.text("Preto mate"));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("Envio CTT: o resumo mostra o envio que pagas, mesmo com portes cobrados a 0", (tester) async {
    await _openWithOneItem(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, "Envio CTT"));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, "Portes cobrados ao cliente"), "0");
    await tester.pumpAndSettle();
    expect(find.text("Envio CTT (pagas tu)"), findsOneWidget);
  });

  testWidgets("entrega em mão: sem linha do envio", (tester) async {
    await _openWithOneItem(tester);
    expect(find.text("Envio CTT (pagas tu)"), findsNothing);
  });
}
