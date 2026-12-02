import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/real_fonts.dart';

/// Tabela ou cartões, pela largura que a lista TEM (não pela do ecrã): no tablet ao alto,
/// com a barra lateral, sobram ~720 px e a tabela escondia Pagamento, Prazo, Total e Lucro.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui", email: "rui@teste.pt", role: UserRole.admin);
}

Future<void> _open(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [demoModeProvider.overrideWith(_Demo.new), sessionProvider.overrideWith(_Admin.new)],
    child: const MaterialApp(home: OrdersScreen()),
  ));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  setUpAll(loadRealFonts);

  testWidgets("720 px (tablet ao alto, ao lado da barra): cartões, sem tabela cortada", (tester) async {
    await _open(tester, 720);
    expect(find.byType(DataTable), findsNothing);
    expect(find.text("Ana Martins"), findsOneWidget);
  });

  testWidgets("1040 px (tablet deitado, ao lado do menu): a tabela inteira", (tester) async {
    await _open(tester, 1040);
    expect(find.byType(DataTable), findsOneWidget);
    expect(find.text("Lucro"), findsOneWidget);
  });
}
