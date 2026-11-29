import 'package:cubico_backoffice/app/app.dart';
import 'package:cubico_backoffice/app/router.dart';
import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Um endereço que não existe (um link errado na web: /#/xpto) mostra uma página
/// em português com o caminho de volta, e não o ecrã de erro do GoRouter em inglês.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui", email: "rui@teste.pt", role: UserRole.admin);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets("um endereço que não existe mostra a página em português e volta ao Dashboard", (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [demoModeProvider.overrideWith(_Demo.new), sessionProvider.overrideWith(_Admin.new)],
        child: const App(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    final container = ProviderScope.containerOf(tester.element(find.byType(App)));

    container.read(routerProvider).go("/xpto");
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(find.text("Esta página não existe."), findsOneWidget);
    expect(find.textContaining("Page Not Found"), findsNothing);

    await tester.tap(find.text("Ir para o Dashboard"));
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(routerProvider).routeInformationProvider.value.uri.path, "/dashboard");
  });
}
