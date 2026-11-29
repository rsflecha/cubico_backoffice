import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/customers/domain/customer.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/domain/order_address.dart';
import 'package:cubico_backoffice/features/orders/presentation/order_detail_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A morada de envio no detalhe da encomenda (a que a Etsy mandou, guardada no cliente).

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

const _braga = Address(id: 7, line1: "Rua das Flores 12", postalCode: "4700-000", city: "Braga");
const _porto = Address(id: 8, line1: "Rua de Cima 3", postalCode: "4000-001", city: "Porto");
final _customers = [Customer(id: 1, name: "Ana", createdAt: DateTime(2026, 11, 1), addresses: const [_braga, _porto])];

Order _order({int? addressId}) => Order(
  id: 1,
  orderNumber: 1,
  channelId: 1,
  customerId: 1,
  customerName: "Ana",
  addressId: addressId,
  createdAt: DateTime(2026, 11, 20),
  updatedAt: DateTime(2026, 11, 20),
);

void main() {
  test("encontra a morada da encomenda pelo id, nas moradas do cliente", () {
    expect(orderAddress(_order(addressId: 8), _customers), _porto);
  });

  test("sem morada na encomenda: null (não se adivinha a do cliente)", () {
    expect(orderAddress(_order(), _customers), isNull);
  });

  test("morada que já não existe: null", () {
    expect(orderAddress(_order(addressId: 99), _customers), isNull);
  });

  test("o address_id da API chega ao modelo", () {
    final o = Order.fromJson({
      "id": 1, "order_number": 1042, "channel_id": 1, "customer_name": "Ana", "address_id": 7,
      "created_at": "2026-11-20 08:00:00", "updated_at": "2026-11-20 08:00:00",
    });
    expect(o.addressId, 7);
  });

  testWidgets("o detalhe da encomenda demo #1042 mostra a morada de envio", (tester) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [demoModeProvider.overrideWith(_Demo.new)],
      child: const MaterialApp(home: OrderDetailScreen(orderId: 1)),
    ));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text("Morada de envio"), findsOneWidget);
    expect(find.text("Rua das Flores 12, 2.º Esq., 4700-000 Braga"), findsOneWidget);
  });
}
