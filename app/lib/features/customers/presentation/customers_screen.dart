import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/customers/domain/customer.dart';
import 'package:cubico_backoffice/features/customers/presentation/customers_providers.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  var _search = "";

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customersProvider);
    final orders = ref.watch(ordersProvider).value ?? <Order>[];
    final isAdmin = ref.watch(sessionProvider)?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Clientes"),
        actions: [
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: FilledButton.icon(
                onPressed: () => context.push("/customers/new"),
                icon: const Icon(Icons.add),
                label: const Text("Novo cliente"),
              ),
            ),
        ],
      ),
      body: customers.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text("Erro: $error")),
        data: (list) {
          final text = _search.trim().toLowerCase();
          final visible = text.isEmpty
              ? list
              : list
                    .where(
                      (c) =>
                          c.name.toLowerCase().contains(text) ||
                          (c.email ?? "").toLowerCase().contains(text) ||
                          (c.instagram ?? "").toLowerCase().contains(text) ||
                          (c.phone ?? "").contains(text),
                    )
                    .toList();

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: "Nome, email, telemóvel ou Instagram",
                ),
                onChanged: (value) => setState(() => _search = value),
              ),
              const SizedBox(height: 16),
              if (visible.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.xl), child: Text("Nenhum cliente encontrado."))
              else
                Card(child: Column(children: [for (final c in visible) _tile(c, orders)])),
            ],
          );
        },
      ),
    );
  }

  /// Uma linha da lista: o cliente, o contacto, e o que já comprou.
  Widget _tile(Customer c, List<Order> orders) {
    // as encomendas deste cliente (as canceladas contam 0 no total, pela regra do modelo)
    final mine = orders.where((o) => o.customerId == c.id).toList();
    final spent = mine.fold(0.0, (sum, o) => sum + o.total);
    final contact = c.email ?? c.phone ?? (c.instagram == null ? null : "@${c.instagram}");

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.goldSurface,
        child: Text(
          c.name.isEmpty ? "?" : c.name[0],
          style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700),
        ),
      ),
      title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      // uma linha só: um email comprido partia a meio ("exem / plo.pt")
      subtitle: Text(contact ?? "Sem contacto", maxLines: 1, overflow: TextOverflow.ellipsis),
      // FittedBox: o total e o nº de encomendas cabem na altura da linha também com a letra grande
      trailing: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(euro(spent), style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.w700)),
            Text(
              mine.length == 1 ? "1 encomenda" : "${mine.length} encomendas",
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      onTap: () => context.push("/customers/${c.id}"),
    );
  }
}
