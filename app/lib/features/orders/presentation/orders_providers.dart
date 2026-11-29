import 'package:cubico_backoffice/core/api/api_client.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/orders/data/api_order_repository.dart';
import 'package:cubico_backoffice/features/orders/data/demo_order_repository.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/domain/order_event.dart';
import 'package:cubico_backoffice/features/orders/domain/order_quick_filter.dart';
import 'package:cubico_backoffice/features/orders/domain/order_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Qual é o repositório das encomendas.
final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  if (ref.watch(demoModeProvider)) return DemoOrderRepository();
  return ApiOrderRepository(ref.watch(dioProvider));
});

/// A lista de encomendas.
/// O histórico de uma encomenda. Vê as encomendas: quando a lista muda (mudar o estado,
/// marcar como paga…), o histórico volta a ser pedido sozinho.
final orderEventsProvider = FutureProvider.autoDispose.family<List<OrderEvent>, int>((ref, orderId) async {
  await ref.watch(ordersProvider.future);
  return ref.watch(orderRepositoryProvider).fetchEvents(orderId);
});

final ordersProvider = FutureProvider<List<Order>>((ref) {
  final repository = ref.watch(orderRepositoryProvider);
  return repository.fetchAll();
});

/// Guarda o estado escolhido nos separadores. null = "Todas".
class SelectedOrderStatusNotifier extends Notifier<OrderStatus?> {
  @override
  OrderStatus? build() => null;

  void select(OrderStatus? status) {
    state = status;
  }
}

/// O estado escolhido nos separadores.
final selectedOrderStatusProvider =
    NotifierProvider<SelectedOrderStatusNotifier, OrderStatus?>(
      SelectedOrderStatusNotifier.new,
    );

/// O filtro que veio de um KPI do Dashboard («Este mês», «Por fazer», «Atrasadas»).
/// null = nenhum. Escolher um tira o estado e o canal, para a lista bater com o número.
class OrderQuickFilterNotifier extends Notifier<OrderQuickFilter?> {
  @override
  OrderQuickFilter? build() => null;

  void select(OrderQuickFilter? filter) {
    state = filter;
    if (filter != null) {
      ref.read(selectedOrderStatusProvider.notifier).select(null);
      ref.read(orderChannelFilterProvider.notifier).select(null);
    }
  }
}

final orderQuickFilterProvider = NotifierProvider<OrderQuickFilterNotifier, OrderQuickFilter?>(
  OrderQuickFilterNotifier.new,
);

/// Guarda o texto da pesquisa. "" = sem pesquisa.
class OrderSearchNotifier extends Notifier<String> {
  @override
  String build() => "";

  void set(String text) {
    state = text;
  }
}

/// O texto da pesquisa.
final orderSearchProvider = NotifierProvider<OrderSearchNotifier, String>(
  OrderSearchNotifier.new,
);

/// Guarda o canal escolhido no filtro. null = todos.
class OrderChannelFilterNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? channelId) {
    state = channelId;
  }
}

/// O canal escolhido no filtro.
final orderChannelFilterProvider =
    NotifierProvider<OrderChannelFilterNotifier, int?>(
      OrderChannelFilterNotifier.new,
    );
