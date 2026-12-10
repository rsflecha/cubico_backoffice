import 'package:cubico_backoffice/features/orders/data/demo_order_repository.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/production/data/demo_print_job_repository.dart';
import 'package:cubico_backoffice/features/production/domain/print_job.dart';
import 'package:cubico_backoffice/features/production/domain/production_service.dart';
import 'package:flutter_test/flutter_test.dart';

// A ligação entre a encomenda e as tarefas dela, nos dois sentidos.
// Dados demo: #1041 (id 2) «Em produção» com a tarefa 1 a imprimir;
// #1037 (id 4) «Pronta» com a tarefa 2 concluída; a tarefa 3 é manual (sem encomenda).
void main() {
  late DemoOrderRepository orders;
  late DemoPrintJobRepository jobs;
  late ProductionService service;

  setUp(() {
    orders = DemoOrderRepository();
    jobs = DemoPrintJobRepository();
    service = ProductionService(jobs, orders);
  });

  Future<Order> order(int id) async => (await orders.fetchAll()).firstWhere((o) => o.id == id);
  Future<PrintJob> job(int id) async => (await jobs.fetchAll()).firstWhere((j) => j.id == id);

  group("Produção → encomenda (syncOrder)", () {
    test("a última tarefa concluída passa a encomenda a Pronta", () async {
      await jobs.update((await job(1)).copyWith(status: PrintJobStatus.done));
      await service.syncOrder(2);
      expect((await order(2)).status, OrderStatus.ready);
    });

    test("a imprimir ou em pós-processamento: continua Em produção", () async {
      await jobs.update((await job(1)).copyWith(status: PrintJobStatus.postProcessing));
      await service.syncOrder(2);
      expect((await order(2)).status, OrderStatus.inProduction);
    });

    test("tirar a tarefa de Concluído volta a pôr a Pronta em produção", () async {
      await jobs.update((await job(2)).copyWith(status: PrintJobStatus.printing));
      await service.syncOrder(4);
      expect((await order(4)).status, OrderStatus.inProduction);
    });
  });

  group("Encomenda → Produção (completeOpenJobs)", () {
    test("passa as tarefas por concluir a Concluído, com hora de fim", () async {
      final now = DateTime(2026, 12, 10, 15);
      final changed = await service.completeOpenJobs(2, now);
      expect(changed, 1);
      final done = await job(1);
      expect(done.status, PrintJobStatus.done);
      expect(done.finishedAt, now);
      expect(done.startedAt, isNotNull); // já tinha começado: fica a hora que tinha
      expect(done.startedAt, isNot(now));
    });

    test("não mexe nas já concluídas nem nas de outras encomendas", () async {
      final before2 = await job(2);
      final before3 = await job(3);
      expect(await service.completeOpenJobs(4, DateTime(2026, 12, 10)), 0);
      expect(await job(2), before2);
      expect(await job(3), before3);
    });

    test("uma tarefa que nunca começou ganha início e fim", () async {
      final created = await jobs.create(const PrintJob(id: 0, orderId: 2, variantId: 1, estimatedMin: 30));
      final now = DateTime(2026, 12, 10, 16);
      await service.completeOpenJobs(2, now);
      final done = await job(created.id);
      expect(done.status, PrintJobStatus.done);
      expect(done.startedAt, now);
      expect(done.finishedAt, now);
    });
  });
}
