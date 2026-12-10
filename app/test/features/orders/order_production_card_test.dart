import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/orders/data/demo_order_repository.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/presentation/order_detail_screen.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/production/data/demo_print_job_repository.dart';
import 'package:cubico_backoffice/features/production/domain/print_job.dart';
import 'package:cubico_backoffice/features/production/presentation/production_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// O detalhe da encomenda mostra em que ponto está a produção, e avançar a encomenda à mão
/// pergunta o que fazer às tarefas por concluir.
///
/// Dados demo: #1041 (id 2) «Em produção» com a tarefa 1 a imprimir;
/// #1037 (id 4) «Pronta» com a tarefa 2 concluída.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

typedef _Repos = ({DemoOrderRepository orders, DemoPrintJobRepository jobs});

Future<_Repos> _open(WidgetTester tester, int orderId) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final orders = DemoOrderRepository();
  final jobs = DemoPrintJobRepository();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      demoModeProvider.overrideWith(_Demo.new),
      orderRepositoryProvider.overrideWithValue(orders),
      printJobRepositoryProvider.overrideWithValue(jobs),
    ],
    child: MaterialApp(home: OrderDetailScreen(orderId: orderId)),
  ));
  await _settle(tester);
  return (orders: orders, jobs: jobs);
}

/// Os repositórios demo usam Future.delayed: deixar passar o tempo aos bocados.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Future<OrderStatus> _orderStatus(WidgetTester tester, _Repos r, int id) async =>
    (await tester.runAsync(r.orders.fetchAll))!.firstWhere((o) => o.id == id).status;

Future<PrintJobStatus> _jobStatus(WidgetTester tester, _Repos r, int id) async =>
    (await tester.runAsync(r.jobs.fetchAll))!.firstWhere((j) => j.id == id).status;

Future<void> _markReady(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, "Marcar como pronta"));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("o cartão Produção mostra a coluna de cada tarefa", (tester) async {
    await _open(tester, 2);
    expect(find.text("Produção"), findsWidgets); // o título do cartão (e a linha do custo)
    expect(find.text("A imprimir"), findsOneWidget);
    expect(find.text("0 de 1 concluída"), findsOneWidget);
  });

  testWidgets("Pronta com tarefas por concluir: pergunta, e «Passar a Concluído» acerta as duas", (tester) async {
    final r = await _open(tester, 2);
    await _markReady(tester);
    expect(find.text("Há 1 tarefa por concluir na Produção"), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, "Passar a Concluído"));
    await _settle(tester);
    expect(await _orderStatus(tester, r, 2), OrderStatus.ready);
    expect(await _jobStatus(tester, r, 1), PrintJobStatus.done);
  });

  testWidgets("«Só a encomenda» avança a encomenda e deixa a tarefa onde estava", (tester) async {
    final r = await _open(tester, 2);
    await _markReady(tester);
    await tester.tap(find.text("Só a encomenda"));
    await _settle(tester);
    expect(await _orderStatus(tester, r, 2), OrderStatus.ready);
    expect(await _jobStatus(tester, r, 1), PrintJobStatus.printing);
  });

  testWidgets("«Cancelar» não mexe em nada", (tester) async {
    final r = await _open(tester, 2);
    await _markReady(tester);
    await tester.tap(find.text("Cancelar"));
    await _settle(tester);
    expect(await _orderStatus(tester, r, 2), OrderStatus.inProduction);
    expect(await _jobStatus(tester, r, 1), PrintJobStatus.printing);
  });

  testWidgets("tarefas todas concluídas: avança sem perguntar", (tester) async {
    final r = await _open(tester, 4); // Pronta, tarefa concluída
    await tester.tap(find.widgetWithText(FilledButton, "Marcar como enviada"));
    await _settle(tester);
    expect(find.textContaining("por concluir na Produção"), findsNothing);
    expect(await _orderStatus(tester, r, 4), OrderStatus.shipped);
  });
}
