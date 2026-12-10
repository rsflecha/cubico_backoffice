import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/real_fonts.dart';

/// Na lista, uma encomenda «Em produção» diz quantas tarefas já estão concluídas.
/// Dados demo: só a #1041 está em produção, com 1 tarefa a imprimir.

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
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  setUpAll(loadRealFonts);

  for (final width in [400.0, 1400.0]) {
    testWidgets("${width.toInt()} px: «0 de 1 concluída» só na encomenda em produção", (tester) async {
      await _open(tester, width);
      expect(find.text("0 de 1 concluída"), findsOneWidget);
      expect(find.textContaining("concluída"), findsOneWidget); // a Pronta não repete «1 de 1»
      expect(tester.takeException(), isNull); // nada transborda na linha da tabela
    });
  }
}
