import 'package:cubico_backoffice/features/production/domain/print_job.dart';

/// Em que ponto está a produção de uma encomenda: as tarefas dela e em que coluna estão.
///
/// A encomenda só tem um estado para a produção toda («Em produção»); isto mostra o resto
/// (quantas a imprimir, quantas em pós-processamento…) sem precisar de mais estados.
class OrderProduction {
  const OrderProduction(this.jobs);

  /// As tarefas da encomenda, pela ordem em que vieram.
  final List<PrintJob> jobs;

  int get total => jobs.length;

  int count(PrintJobStatus status) => jobs.where((j) => j.status == status).length;

  int get done => count(PrintJobStatus.done);

  /// As que ainda não chegaram a «Concluído».
  int get open => total - done;

  /// Para a lista de encomendas: «1 de 3 concluídas». null = a encomenda não tem tarefas.
  String? get summary => total == 0 ? null : "$done de $total ${total == 1 ? "concluída" : "concluídas"}";
}

/// A produção de uma encomenda, a partir de todas as tarefas.
OrderProduction orderProduction(Iterable<PrintJob> jobs, int orderId) =>
    OrderProduction([for (final j in jobs) if (j.orderId == orderId) j]);

/// A produção de cada encomenda que tem tarefas (as manuais, sem encomenda, ficam de fora).
Map<int, OrderProduction> productionByOrder(Iterable<PrintJob> jobs) {
  final byOrder = <int, List<PrintJob>>{};
  for (final j in jobs) {
    final id = j.orderId;
    if (id != null) (byOrder[id] ??= []).add(j);
  }
  return {for (final e in byOrder.entries) e.key: OrderProduction(e.value)};
}
