import 'package:cubico_backoffice/features/production/domain/order_production.dart';
import 'package:cubico_backoffice/features/production/domain/print_job.dart';
import 'package:flutter_test/flutter_test.dart';

// Em que ponto está a produção de cada encomenda: quantas tarefas tem e em que coluna.
void main() {
  PrintJob job(int id, int? orderId, PrintJobStatus status) =>
      PrintJob(id: id, orderId: orderId, variantId: 1, estimatedMin: 60, status: status);

  final jobs = [
    job(1, 10, PrintJobStatus.queued),
    job(2, 10, PrintJobStatus.printing),
    job(3, 10, PrintJobStatus.done),
    job(4, 20, PrintJobStatus.postProcessing),
    job(5, null, PrintJobStatus.queued), // tarefa manual: não é de nenhuma encomenda
  ];

  test("conta as tarefas da encomenda por coluna", () {
    final p = orderProduction(jobs, 10);
    expect(p.total, 3);
    expect(p.done, 1);
    expect(p.open, 2);
    expect(p.count(PrintJobStatus.queued), 1);
    expect(p.count(PrintJobStatus.printing), 1);
    expect(p.count(PrintJobStatus.postProcessing), 0);
    expect(p.jobs.map((j) => j.id), [1, 2, 3]);
  });

  test("encomenda sem tarefas: vazio, sem resumo", () {
    final p = orderProduction(jobs, 99);
    expect(p.total, 0);
    expect(p.open, 0);
    expect(p.summary, isNull);
  });

  test("resumo curto para a lista", () {
    expect(orderProduction(jobs, 10).summary, "1 de 3 concluídas");
    expect(orderProduction(jobs, 20).summary, "0 de 1 concluída");
    expect(orderProduction([job(1, 7, PrintJobStatus.done)], 7).summary, "1 de 1 concluída");
  });

  test("por encomenda: só as que têm tarefas, sem as manuais", () {
    final byOrder = productionByOrder(jobs);
    expect(byOrder.keys, unorderedEquals([10, 20]));
    expect(byOrder[20]!.total, 1);
  });
}
