import 'package:cubico_backoffice/features/auth/domain/app_user.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/dashboard/domain/month_summary.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/domain/order_quick_filter.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Os filtros que os KPIs do Dashboard abrem nas Encomendas. Contam o MESMO que o
/// Dashboard: o número do cartão e o tamanho da lista têm de bater.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

class _Admin extends SessionNotifier {
  @override
  AppUser? build() => const AppUser(id: 1, name: "Rui", email: "rui@teste.pt", role: UserRole.admin);
}

final _now = DateTime(2026, 11, 29, 15);

Order _o(int n, DateTime created, {OrderStatus status = OrderStatus.pending, DateTime? shipBy}) => Order(
  id: n,
  orderNumber: 1000 + n,
  channelId: 1,
  customerName: "Cliente $n",
  status: status,
  shipByDate: shipBy,
  createdAt: created,
  updatedAt: created,
  lines: const [OrderLine(id: 1, variantId: 1, unitPrice: 10, unitCost: 2)],
);

final _orders = [
  _o(1, DateTime(2026, 11, 1, 0, 5)), // este mês, logo no início
  _o(2, DateTime(2026, 11, 20), status: OrderStatus.delivered),
  _o(3, DateTime(2026, 11, 21), status: OrderStatus.cancelled), // cancelada: não conta
  _o(4, DateTime(2026, 10, 31, 23, 59), shipBy: DateTime(2026, 11, 10)), // mês passado, atrasada
  _o(5, DateTime(2026, 11, 28), status: OrderStatus.inProduction, shipBy: DateTime(2026, 11, 29)), // prazo hoje: a tempo
];

void main() {
  List<int> numbers(OrderQuickFilter f) => [for (final o in _orders) if (f.matches(o, _now)) o.id];

  test("«Este mês»: as deste mês, sem as canceladas", () {
    expect(numbers(OrderQuickFilter.thisMonth), [1, 2, 5]);
  });

  test("«Este mês» conta o mesmo que o KPI «Encomendas do mês»", () {
    expect(numbers(OrderQuickFilter.thisMonth).length, monthComparison(_orders, _now).current.orders);
  });

  test("«Por fazer»: pendentes e em produção, de qualquer mês", () {
    expect(numbers(OrderQuickFilter.toDo), [1, 4, 5]);
  });

  test("«Atrasadas»: a regra das atrasadas (no dia do prazo ainda está a tempo)", () {
    expect(numbers(OrderQuickFilter.overdue), [4]);
  });

  testWidgets("na lista: o filtro aparece como etiqueta e tira-se com o ✕", (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // o ecrã usa a hora de agora: as datas contam a partir de hoje (com datas fixas,
    // o teste passava a 29/11 e falhava a 01/12, quando o prazo de 29/11 ficou para trás)
    final today = DateTime.now();
    final live = [
      _o(1, today, shipBy: today.add(const Duration(days: 10))), // pendente, a tempo
      _o(4, today.subtract(const Duration(days: 40)), shipBy: today.subtract(const Duration(days: 10))), // atrasada
      _o(2, today, status: OrderStatus.delivered),
    ];
    final container = ProviderContainer(overrides: [
      demoModeProvider.overrideWith(_Demo.new),
      sessionProvider.overrideWith(_Admin.new),
      ordersProvider.overrideWith((ref) async => live),
    ]);
    addTearDown(container.dispose);
    container.read(orderQuickFilterProvider.notifier).select(OrderQuickFilter.overdue);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: OrdersScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text("Atrasadas"), findsOneWidget); // a etiqueta
    // os separadores contam só o que o filtro deixa ver (antes diziam «Todas · 5»)
    expect(find.text("Todas · 1"), findsOneWidget);
    expect(find.text("Pendentes · 1"), findsOneWidget);
    expect(find.text("Cliente 4"), findsOneWidget);
    expect(find.text("Cliente 1"), findsNothing);

    await tester.tap(find.byTooltip("Tirar o filtro «Atrasadas»"));
    await tester.pumpAndSettle();
    expect(container.read(orderQuickFilterProvider), isNull);
    expect(find.text("Cliente 1"), findsOneWidget);
  });
}
