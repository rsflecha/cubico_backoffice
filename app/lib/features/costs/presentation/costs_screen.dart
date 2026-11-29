import 'package:cubico_backoffice/features/costs/presentation/tabs/components_tab.dart';
import 'package:cubico_backoffice/features/costs/presentation/tabs/energy_tab.dart';
import 'package:cubico_backoffice/features/costs/presentation/tabs/fees_tab.dart';
import 'package:cubico_backoffice/features/costs/presentation/tabs/filaments_tab.dart';
import 'package:cubico_backoffice/features/costs/presentation/tabs/margins_tab.dart';
import 'package:cubico_backoffice/features/costs/presentation/tabs/shipping_tab.dart';
import 'package:cubico_backoffice/features/purchases/presentation/purchases_tab.dart';
import 'package:material_ui/material_ui.dart';

class CostsScreen extends StatelessWidget {
  const CostsScreen({super.key, this.initialTab = 0});

  /// O separador que abre primeiro. O KPI «Custos fixos do mês» abre o último
  /// (`/costs?tab=fixos`, ver [tabFromQuery]).
  final int initialTab;

  /// O índice do separador pedido no endereço; desconhecido = o primeiro.
  static int tabFromQuery(String? tab) => tab == "fixos" ? 6 : 0;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      // a key muda com o separador pedido: o ramo da navegação fica vivo, e sem isto
      // o separador escolhido no endereço só contava na primeira vez
      key: ValueKey(initialTab),
      initialIndex: initialTab,
      length: 7,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Custos e preços"),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: "Energia e impressoras"),
              Tab(text: "Filamentos"),
              Tab(text: "Embalagens e componentes"),
              Tab(text: "Compras a fornecedores"),
              Tab(text: "Portes de envio"),
              Tab(text: "Taxas"),
              Tab(text: "Margens e custos fixos"),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            EnergyTab(),
            FilamentsTab(),
            ComponentsTab(),
            PurchasesTab(),
            ShippingTab(),
            FeesTab(),
            MarginsTab(),
          ],
        ),
      ),
    );
  }
}