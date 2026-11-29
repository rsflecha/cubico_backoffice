import 'package:cubico_backoffice/features/production/data/demo_print_job_repository.dart';
import 'package:cubico_backoffice/features/production/domain/print_job.dart';
import 'package:cubico_backoffice/features/production/presentation/production_providers.dart';
import 'package:cubico_backoffice/features/production/presentation/production_screen.dart';
import 'package:cubico_backoffice/features/products/presentation/products_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Quando o tempo estimado acaba, a impressão NÃO passa sozinha para pós-processamento
/// (a app não sabe se a impressora acabou mesmo): avisa «Deve ter acabado» e dá um
/// botão para confirmar com um toque. Decisão do Rui, 2026-11-29.

class _Recording extends DemoPrintJobRepository {
  final saved = <PrintJob>[];

  @override
  Future<PrintJob> update(PrintJob job) async {
    saved.add(job);
    return job;
  }
}

void main() {
  final start = DateTime(2026, 11, 29, 10);
  final printing = PrintJob(id: 1, variantId: 1, estimatedMin: 60, status: PrintJobStatus.printing, startedAt: start);

  group("deve ter acabado", () {
    test("a imprimir, antes do tempo: ainda não", () {
      expect(printing.shouldBeDoneAt(start.add(const Duration(minutes: 59))), isFalse);
    });

    test("a imprimir, com o tempo passado: sim", () {
      expect(printing.shouldBeDoneAt(start.add(const Duration(minutes: 60))), isTrue);
    });

    test("noutra coluna, ou sem hora de início, ou sem tempo estimado: nunca", () {
      final later = start.add(const Duration(hours: 5));
      expect(printing.copyWith(status: PrintJobStatus.postProcessing).shouldBeDoneAt(later), isFalse);
      expect(printing.copyWith(startedAt: null).shouldBeDoneAt(later), isFalse);
      expect(printing.copyWith(estimatedMin: 0).shouldBeDoneAt(later), isFalse);
    });
  });

  testWidgets("no quadro: o aviso aparece e o botão passa para pós-processamento", (tester) async {
    final job = printing.copyWith(startedAt: DateTime.now().subtract(const Duration(hours: 3)), notes: "Teste");
    final repo = _Recording();
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        printJobsProvider.overrideWith((ref) async => [job]),
        printJobRepositoryProvider.overrideWithValue(repo),
        allVariantsProvider.overrideWith((ref) async => []),
        productsProvider.overrideWith((ref) async => []),
      ],
      child: const MaterialApp(home: ProductionScreen()),
    ));
    await tester.pumpAndSettle();

    // no cartão da coluna e no cartão escuro do topo
    expect(find.text("Deve ter acabado"), findsOneWidget);
    expect(find.text("deve ter acabado"), findsOneWidget);
    await tester.tap(find.text("Passar a pós-processamento"));
    await tester.pumpAndSettle();
    expect(repo.saved.single.status, PrintJobStatus.postProcessing);
  });

  testWidgets("ainda a meio: sem aviso nem botão de confirmar", (tester) async {
    final job = printing.copyWith(startedAt: DateTime.now().subtract(const Duration(minutes: 10)));
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        printJobsProvider.overrideWith((ref) async => [job]),
        allVariantsProvider.overrideWith((ref) async => []),
        productsProvider.overrideWith((ref) async => []),
      ],
      child: const MaterialApp(home: ProductionScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text("Deve ter acabado"), findsNothing);
    expect(find.text("Passar a pós-processamento"), findsNothing);
  });
}
