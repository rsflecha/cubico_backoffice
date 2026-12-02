import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/orders/data/demo_order_repository.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/presentation/create_order_screen.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/orders/presentation/widgets/product_picker_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Vendas da Vinted: o cliente paga o envio à Vinted e escolhe a transportadora.
/// A entrega «Envio pela Vinted» (delivery_method other) vai com portes a 0.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

class _Spy extends DemoOrderRepository {
  Order? sent;

  @override
  Future<Order> create(Order draft) {
    sent = draft;
    return super.create(draft);
  }
}

Future<_Spy> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final spy = _Spy();
  final router = GoRouter(routes: [
    GoRoute(path: "/", builder: (_, _) => const CreateOrderScreen()),
    GoRoute(path: "/orders/:id", builder: (_, _) => const Text("detalhe")),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      demoModeProvider.overrideWith(_Demo.new),
      orderRepositoryProvider.overrideWithValue(spy),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.pump(const Duration(seconds: 2));
  return spy;
}

void main() {
  testWidgets("com a Vinted: «Envio pela Vinted» já escolhido, portes 0 e a transportadora", (tester) async {
    final spy = await _open(tester);

    expect(find.text("Envio pela Vinted"), findsNothing); // ainda não é a Vinted
    await tester.tap(find.widgetWithText(ChoiceChip, "Vinted"));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, "Envio pela Vinted"), findsOneWidget);
    final chip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, "Envio pela Vinted"));
    expect(chip.selected, isTrue);

    await tester.enterText(find.widgetWithText(TextField, "Nome ou referência"), "Joana");
    await tester.enterText(find.widgetWithText(TextField, "Transportadora (opcional)"), " InPost ");
    await tester.tap(find.text("Adicionar produto do catálogo"));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(ProductPickerDialog), matching: find.text("Suporte de auscultadores")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Preto mate"));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, "Criar encomenda"));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    final sent = spy.sent!;
    expect(sent.deliveryMethod, DeliveryMethod.other);
    expect(sent.carrierName, "InPost");
    expect(sent.shippingCharged, 0);
    expect(sent.shippingPaid, 0);
    expect(sent.toJson()["delivery_method"], "other");
  });

  testWidgets("ao sair da Vinted, a entrega volta a «Entrega em mão»", (tester) async {
    await _open(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, "Vinted"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, "Instagram"));
    await tester.pumpAndSettle();
    expect(find.text("Envio pela Vinted"), findsNothing);
    expect(find.widgetWithText(TextField, "Transportadora (opcional)"), findsNothing);
    final hand = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, "Entrega em mão"));
    expect(hand.selected, isTrue);
  });
}
