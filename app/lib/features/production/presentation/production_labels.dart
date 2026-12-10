import 'package:cubico_backoffice/features/production/domain/print_job.dart';

/// O nome de cada coluna do quadro (o mesmo no quadro e no detalhe da encomenda).
extension PrintJobStatusLabel on PrintJobStatus {
  String get label => switch (this) {
    PrintJobStatus.queued => "Por imprimir",
    PrintJobStatus.printing => "A imprimir",
    PrintJobStatus.postProcessing => "Pós-processamento",
    PrintJobStatus.done => "Concluído",
  };
}
