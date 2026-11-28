import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// O resumo "Investimento e retorno" tem de se refazer quando mudam as coisas de que depende
/// (custos fixos, encomendas, stock), e não só quando se grava uma compra.

class _Demo extends DemoModeNotifier {
  @override
  bool build() => true;
}

void main() {
  test("depois de gravar um custo fixo, o resumo é recalculado", () async {
    final container = ProviderContainer(overrides: [demoModeProvider.overrideWith(_Demo.new)]);
    addTearDown(container.dispose);

    final before = await container.read(investmentSummaryProvider.future);
    expect(before.fixedCostsUnconfirmed, greaterThan(0)); // o demo traz custos por confirmar

    // grava um custo por confirmar como confirmado, como faz o cartão dos custos fixos
    final repository = container.read(fixedCostRepositoryProvider);
    final pending = (await container.read(fixedCostsProvider.future)).firstWhere((c) => !c.datesConfirmed);
    await repository.update(pending.copyWith(datesConfirmed: true));
    container.invalidate(fixedCostsProvider);

    final after = await container.read(investmentSummaryProvider.future);
    expect(after.fixedCostsUnconfirmed, before.fixedCostsUnconfirmed - 1);
  });
}
