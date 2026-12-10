import 'package:cubico_backoffice/core/api/api_exception.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/customers/domain/customer.dart';
import 'package:cubico_backoffice/features/customers/presentation/customers_providers.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/domain/order_address.dart';
import 'package:cubico_backoffice/features/orders/presentation/order_labels.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/orders/presentation/widgets/mark_paid_dialog.dart';
import 'package:cubico_backoffice/features/orders/presentation/widgets/status_badge.dart';
import 'package:cubico_backoffice/features/production/domain/order_production.dart';
import 'package:cubico_backoffice/features/production/domain/print_job.dart';
import 'package:cubico_backoffice/features/production/presentation/production_labels.dart';
import 'package:cubico_backoffice/features/production/presentation/production_providers.dart';
import 'package:cubico_backoffice/features/products/domain/product.dart';
import 'package:cubico_backoffice/features/products/domain/variant.dart';
import 'package:cubico_backoffice/features/products/presentation/products_providers.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cubico_backoffice/features/auth/presentation/auth_providers.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider).value ?? [];
    final order = orders.where((o) => o.id == orderId).firstOrNull;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text("Encomenda não encontrada.")),
      );
    }

    final channels = ref.watch(salesChannelsProvider).value ?? [];
    final channel = channels.where((c) => c.id == order.channelId).firstOrNull;
    final products = ref.watch(productsProvider).value ?? [];
    final variants = ref.watch(allVariantsProvider).value ?? <Variant>[];
    final canSeeCosts = ref.watch(sessionProvider)?.canSeeCosts ?? false;
    // as tarefas desta encomenda no quadro da Produção (vazio enquanto não chegam)
    final production = orderProduction(ref.watch(printJobsProvider).value ?? const <PrintJob>[], order.id);

    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1100;
    // no telemóvel, o botão do próximo estado sai da barra de cima (tapava o estado)
    // e passa para uma barra fixa em baixo, à largura toda
    final isPhone = width < 600;
    final gap = isPhone ? 16.0 : 24.0;

    /// Grava a encomenda com o pagamento (e talvez o estado) novos. Se falhar, diz porquê.
    /// Paga e ainda pendente: vai sozinha para "Por imprimir" (com a API, é a API que o faz;
    /// no modo demo, é o startIfPaid).
    Future<void> savePayment(Order changed) async {
      try {
        final saved = await ref.read(orderRepositoryProvider).update(changed.copyWith(updatedAt: DateTime.now()));
        final variants = await ref.read(allVariantsProvider.future);
        if (await ref.read(productionServiceProvider).startIfPaid(saved, variants)) {
          ref.invalidate(printJobsProvider);
        }
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Não foi possível gravar o pagamento. ${error is ApiException ? error.message : "Tenta outra vez."}"),
          ));
        }
      }
      ref.invalidate(ordersProvider); // a lista, o detalhe e o histórico vão buscar outra vez
    }

    /// O botão "Marcar como pago" do cartão Pagamento: escolhe o método e grava.
    Future<void> markPaid() async {
      final method = await showDialog<String>(
        context: context,
        builder: (_) => MarkPaidDialog(initialMethod: order.paymentMethod),
      );
      if (method == null || method.isEmpty) return;
      await savePayment(order.copyWith(paymentStatus: PaymentStatus.paid, paymentMethod: method));
    }

    /// "Cancelar encomenda" (menu ⋮ da barra de cima): pergunta primeiro e grava o estado.
    /// A API guarda no Histórico quem cancelou; as tarefas por imprimir saem do quadro
    /// (o printJobsProvider esconde-as), mas não se apagam.
    Future<void> cancelOrder() async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text("Cancelar a encomenda #${order.orderNumber}?"),
          content: const Text(
            "Fica cancelada: conta 0 € recebidos, 0 € de custo e 0 € de lucro, "
            "e os artigos que ainda não foram impressos saem da Produção.\n\n"
            "Não há forma de a voltar a pôr ativa.",
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text("Não")),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Theme.of(dialogContext).colorScheme.error),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text("Cancelar encomenda"),
            ),
          ],
        ),
      );
      if (ok != true) return;
      try {
        await ref
            .read(orderRepositoryProvider)
            .update(order.copyWith(status: OrderStatus.cancelled, updatedAt: DateTime.now()));
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Não foi possível cancelar. ${error is ApiException ? error.message : "Tenta outra vez."}"),
          ));
        }
      }
      ref.invalidate(ordersProvider);
      ref.invalidate(printJobsProvider);
    }

    /// Passa a encomenda para o estado seguinte.
    Future<void> advance() async {
      final next = order.nextStatus!;
      // à mão para Pronta (ou mais à frente) com tarefas por concluir no quadro:
      // pergunta o que lhes fazer, senão ficavam no quadro como se faltasse imprimir
      if (next != OrderStatus.inProduction) {
        final List<PrintJob> jobs;
        try {
          jobs = await ref.read(printJobsProvider.future);
        } catch (_) {
          return; // sem saber das tarefas não se avança às cegas (o ecrã mostra o erro do quadro)
        }
        final open = orderProduction(jobs, order.id).open;
        if (open > 0) {
          if (!context.mounted) return;
          final choice = await showDialog<_OpenJobsChoice>(
            context: context,
            builder: (_) => _OpenJobsDialog(open: open),
          );
          if (choice == null) return; // cancelou: fica tudo como estava
          if (choice == _OpenJobsChoice.complete) {
            try {
              await ref.read(productionServiceProvider).completeOpenJobs(order.id, DateTime.now());
            } catch (error) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text("Não foi possível concluir as tarefas. ${error is ApiException ? error.message : "Tenta outra vez."}"),
                ));
              }
              ref.invalidate(printJobsProvider);
              return; // a encomenda não avança sem as tarefas
            }
            ref.invalidate(printJobsProvider);
          }
        }
      }
      if (!context.mounted) return;
      // entregar uma encomenda por pagar: pergunta primeiro se já pagou (senão ficava esquecida)
      if (next == OrderStatus.delivered && order.paymentStatus == PaymentStatus.unpaid) {
        final method = await showDialog<String>(
          context: context,
          builder: (_) => MarkPaidDialog(initialMethod: order.paymentMethod, deliver: true),
        );
        if (method == null) return; // cancelou: fica como estava
        await savePayment(method.isEmpty
            ? order.copyWith(status: next) // entregue, mas continua por pagar
            : order.copyWith(status: next, paymentStatus: PaymentStatus.paid, paymentMethod: method));
        return;
      }
      if (next == OrderStatus.inProduction) {
        // enviar para produção: cria as tarefas no quadro
        final variants = ref.read(allVariantsProvider).value ?? <Variant>[];
        await ref
            .read(productionServiceProvider)
            .sendToProduction(order, variants);
        ref.invalidate(printJobsProvider);
      } else {
        await ref
            .read(orderRepositoryProvider)
            .update(order.copyWith(status: next, updatedAt: DateTime.now()));
      }
      ref.invalidate(ordersProvider);
    }

    // coluna da esquerda: o que se vendeu e as contas
    final leftCards = <Widget>[
      _itemsCard(context, order, variants, products),
      const SizedBox(height: 16),
      if (production.total > 0) ...[
        _productionCard(context, production, variants, products),
        const SizedBox(height: 16),
      ],
      _moneyCard(context, order, channel?.name ?? "canal", canSeeCosts),
    ];

    // coluna da direita: quem, como chega, como pagou
    final rightCards = <Widget>[
      _customerCard(context, order, orderAddress(order, ref.watch(customersProvider).value ?? const [])),
      const SizedBox(height: 16),
      _shippingCard(context, order),
      const SizedBox(height: 16),
      _paymentCard(context, order, onMarkPaid: markPaid),
      const SizedBox(height: 16),
      _HistoryCard(orderId: order.id),
    ];

    // a linha do topo: canal · referência · data
    final subtitle = Text(
      [
        channel?.name ?? "—",
        if (order.externalRef != null) "ref. ${order.externalRef}",
        shortDate(order.createdAt),
      ].join(" · "),
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(
              "#${order.orderNumber}",
              style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 12),
            StatusBadge(order.status),
          ],
        ),
        actions: [
          if (order.nextStatus != null && !isPhone)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: FilledButton(
                onPressed: advance,
                child: Text(order.nextStatus!.actionLabel),
              ),
            ),
          // cancelar: só enquanto não saiu (pendente, em produção ou pronta)
          if (canCancelOrder(order))
            PopupMenuButton<String>(
              tooltip: "Mais opções",
              onSelected: (_) => cancelOrder(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: "cancel", child: Text("Cancelar encomenda")),
              ],
            ),
        ],
      ),
      bottomNavigationBar: order.nextStatus != null && isPhone
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  onPressed: advance,
                  child: Text(order.nextStatus!.actionLabel),
                ),
              ),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(gap, 16, gap, 0),
            child: _statusSteps(context, order),
          ),
          Expanded(
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: ListView(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          children: [
                            subtitle,
                            const SizedBox(height: 16),
                            ...leftCards,
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(0, 24, 24, 24),
                          children: [const SizedBox(height: 32), ...rightCards],
                        ),
                      ),
                    ],
                  )
                // estreito (telemóvel e iPad ao alto): tudo numa coluna
                : ListView(
                    padding: EdgeInsets.all(gap),
                    children: [
                      subtitle,
                      const SizedBox(height: 16),
                      ...leftCards,
                      const SizedBox(height: 16),
                      ...rightCards,
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// O cartão "Artigos": uma linha por artigo, com nome, SKU, quantidade e total.
  Widget _itemsCard(
    BuildContext context,
    Order order,
    List<Variant> variants,
    List<Product> products,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Artigos", style: Theme.of(context).textTheme.titleMedium),
            for (final line in order.lines) ...[
              const Divider(height: 24),
              Builder(
                builder: (context) {
                  final variant = variants
                      .where((v) => v.id == line.variantId)
                      .firstOrNull;
                  final quantityText = Text(
                    "${line.quantity} × ${euro(line.unitPrice)}",
                    style: AppTextStyles.mono,
                  );
                  // num cartão estreito, "2 × 12,00 €" passa para baixo do SKU
                  // e o nome fica com mais espaço
                  final narrow = MediaQuery.sizeOf(context).width < 600;
                  return Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              // "Suporte F1 · Hamilton": só "Hamilton" não dizia que produto era
                              variant?.titleWith(
                                    products
                                        .where((p) => p.id == variant.productId)
                                        .firstOrNull
                                        ?.name,
                                  ) ??
                                  "Variante ${line.variantId}",
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              "SKU ${variant?.sku ?? "—"}",
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (narrow) quantityText,
                            if (line.customization != null)
                              Text(
                                "Personalização: «${line.customization}»",
                                style: TextStyle(color: AppColors.goldText),
                              ),
                          ],
                        ),
                      ),
                      if (!narrow) ...[quantityText, const SizedBox(width: 24)],
                      if (narrow) const SizedBox(width: 12),
                      Text(
                        euro(line.quantity * line.unitPrice - line.discount),
                        style: AppTextStyles.mono.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// O cartão com o recebido (à esquerda) e os custos com o lucro (à direita, só para quem pode ver).
  /// O cartão "Produção": cada tarefa desta encomenda e a coluna do quadro onde está.
  /// A encomenda só diz «Em produção»; isto mostra o avanço de cada artigo.
  Widget _productionCard(
    BuildContext context,
    OrderProduction production,
    List<Variant> variants,
    List<Product> products,
  ) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text("Produção", style: Theme.of(context).textTheme.titleMedium)),
                Text(production.summary!, style: small),
              ],
            ),
            for (final job in production.jobs) ...[
              const Divider(height: 24),
              Builder(builder: (context) {
                final variant = variants.where((v) => v.id == job.variantId).firstOrNull;
                final name = variant?.titleWith(
                      products.where((p) => p.id == variant.productId).firstOrNull?.name,
                    ) ??
                    "Variante ${job.variantId}";
                final done = job.status == PrintJobStatus.done;
                return Row(
                  children: [
                    Expanded(child: Text("${job.quantity} × $name")),
                    const SizedBox(width: 12),
                    Text(
                      job.status.label,
                      style: TextStyle(fontWeight: FontWeight.w600, color: done ? AppColors.success : null),
                    ),
                  ],
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _moneyCard(
    BuildContext context,
    Order order,
    String channelName,
    bool canSeeCosts,
  ) {
    final marginPct = order.total > 0 ? order.profit / order.total * 100 : 0;
    final title = Theme.of(context).textTheme.titleMedium;

    final received = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Recebido", style: title),
        const SizedBox(height: 8),
        _moneyRow("Artigos", order.itemsTotal),
        _moneyRow("Portes cobrados", order.shippingCharged),
        const Divider(),
        _moneyRow("Total", order.total, bold: true),
      ],
    );

    final costs = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Custos", style: title),
        const SizedBox(height: 8),
        _moneyRow("Produção", order.productionCost),
        _moneyRow("Taxas $channelName", order.channelFees),
        _moneyRow("Portes pagos", order.shippingPaid),
        const Divider(),
        Row(
          children: [
            const Expanded(
              child: Text(
                "Lucro",
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              "${euro(order.profit)} · ${marginPct.toStringAsFixed(0)}%",
              style: AppTextStyles.mono.copyWith(
                fontWeight: FontWeight.w700,
                color: profitColor(order),
              ),
            ),
          ],
        ),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        // LayoutBuilder diz quanto espaço o cartão tem (não o ecrã todo).
        // Abaixo de 520 px, lado a lado não cabe ("Lucro" ficava na vertical):
        // Recebido fica em cima e Custos em baixo.
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (!canSeeCosts) return received;
            if (constraints.maxWidth < 520) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [received, const SizedBox(height: 24), costs],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: received),
                const SizedBox(width: 32),
                Expanded(child: costs),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Uma linha de dinheiro: nome à esquerda, valor em € à direita.
  Widget _moneyRow(String label, double value, {bool bold = false}) {
    final weight = bold ? FontWeight.w700 : FontWeight.normal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontWeight: weight)),
          ),
          Text(
            euro(value),
            style: AppTextStyles.mono.copyWith(fontWeight: weight),
          ),
        ],
      ),
    );
  }

  /// Uma linha de informação: nome à esquerda, valor à direita.
  Widget _infoRow(String label, Widget value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          value,
        ],
      ),
    );
  }

  /// As iniciais do nome: "Ana Martins" → "AM".
  String _initials(String name) {
    final parts = name.trim().split(" ").where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return "?";
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// Cartão "Cliente": iniciais, nome, contacto e a morada de envio (a que veio com
  /// a encomenda; null = não há, e nesse caso não se mostra outra do cliente).
  Widget _customerCard(BuildContext context, Order order, Address? address) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Cliente", style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.goldSurface,
                  child: Text(
                    _initials(order.customerName),
                    style: TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.customerName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (order.customerContact != null)
                        Text(order.customerContact!),
                    ],
                  ),
                ),
              ],
            ),
            if (address != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Text("Morada de envio", style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  // dá para selecionar e copiar à mão, para colar no site dos CTT
                  Expanded(child: SelectableText(address.oneLine)),
                  IconButton(
                    tooltip: "Copiar morada",
                    icon: const Icon(Icons.copy_outlined, size: 20),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: address.oneLine));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Morada copiada.")));
                    },
                  ),
                ],
              ),
            ] else if (order.deliveryMethod == DeliveryMethod.carrier) ...[
              const SizedBox(height: AppSpacing.md),
              Text("Sem morada nesta encomenda.", style: TextStyle(color: muted)),
            ],
          ],
        ),
      ),
    );
  }

  /// Cartão "Envio": forma de entrega, transportadora, prazo e seguimento.
  Widget _shippingCard(BuildContext context, Order order) {
    final deadline = order.shipByDate;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Envio", style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _infoRow("Entrega", Text(order.deliveryMethod.label)),
            if (order.carrierName != null)
              _infoRow("Transportadora", Text(order.carrierName!)),
            if (deadline != null)
              _infoRow(
                "Prazo de envio",
                Text(
                  order.isOverdue
                      ? "${shortDate(deadline)} · atrasada"
                      : shortDate(deadline),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: order.isOverdue ? AppColors.danger : null,
                  ),
                ),
              ),
            if (order.trackingCode != null)
              _infoRow(
                "Seguimento",
                Text(order.trackingCode!, style: AppTextStyles.mono),
              ),
          ],
        ),
      ),
    );
  }

  /// Cartão "Pagamento": método e estado.
  /// Enquanto está por pagar (e não foi cancelada), tem o botão "Marcar como pago".
  Widget _paymentCard(BuildContext context, Order order, {required VoidCallback onMarkPaid}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Pagamento", style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _infoRow("Método", Text(order.paymentMethod ?? "—")),
            _infoRow(
              "Estado",
              Text(
                order.paymentStatus.label,
                style: TextStyle(
                  color: order.paymentStatus.color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (order.paymentStatus == PaymentStatus.unpaid && order.status != OrderStatus.cancelled) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onMarkPaid,
                icon: const Icon(Icons.check),
                label: const Text("Marcar como pago"),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// A barra com os 5 passos do fluxo, com o atual destacado.
  Widget _statusSteps(BuildContext context, Order order) {
    const flow = [
      OrderStatus.pending,
      OrderStatus.inProduction,
      OrderStatus.ready,
      OrderStatus.shipped,
      OrderStatus.delivered,
    ];

    // uma cancelada não está no fluxo: mostra só um aviso
    if (order.status == OrderStatus.cancelled) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            "Esta encomenda foi cancelada.",
            style: TextStyle(
              color: order.status.color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    final current = flow.indexOf(order.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        // com pouco espaço, os 5 nomes não cabem: mostram-se só as bolinhas
        // e o nome do passo atual por baixo
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 640;
            final steps = Row(
              children: [
                for (var i = 0; i < flow.length; i++) ...[
                  if (i > 0)
                    const Expanded(child: Divider(indent: 8, endIndent: 8)),
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: i <= current
                        ? AppColors.ink
                        : AppColors.surfaceMuted,
                    child: i < current
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : Text(
                            "${i + 1}",
                            style: TextStyle(
                              fontSize: 12,
                              color: i <= current
                                  ? AppColors.onInk
                                  : AppColors.textMuted,
                            ),
                          ),
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 6),
                    Text(
                      flow[i].label,
                      style: TextStyle(
                        fontWeight: i == current
                            ? FontWeight.w700
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ],
              ],
            );
            if (!compact) return steps;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                steps,
                const SizedBox(height: 8),
                Text(
                  "Passo ${current + 1} de ${flow.length} · ${flow[current].label}",
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Cartão "Histórico": o que mudou na encomenda, quando e quem (a pessoa, a Etsy, ou a app sozinha).
class _HistoryCard extends ConsumerWidget {
  const _HistoryCard({required this.orderId});

  final int orderId;

  /// "22/11/2026 14:05"
  static String _when(DateTime d) {
    String two(int n) => n.toString().padLeft(2, "0");
    return "${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}";
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(orderEventsProvider(orderId));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Histórico", style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...events.when(
              loading: () => [const LinearProgressIndicator()],
              error: (_, _) => [const Text("Não foi possível carregar o histórico.")],
              data: (list) => list.isEmpty
                  ? [const Text("Ainda sem registos.")]
                  : [
                      for (final e in list)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.description),
                              Text(
                                "${_when(e.createdAt)} · ${e.who}",
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}

/// O que fazer às tarefas por concluir quando a encomenda avança à mão.
enum _OpenJobsChoice { complete, orderOnly }

/// «Há 2 tarefas por concluir na Produção»: passá-las a Concluído (o normal: a peça já está
/// feita e o quadro não foi atualizado) ou avançar só a encomenda.
class _OpenJobsDialog extends StatelessWidget {
  const _OpenJobsDialog({required this.open});

  final int open;

  @override
  Widget build(BuildContext context) {
    final one = open == 1;
    return AlertDialog(
      title: Text(one ? "Há 1 tarefa por concluir na Produção" : "Há $open tarefas por concluir na Produção"),
      content: Text(
        one
            ? "Passá-la a Concluído? Sai do quadro como feita."
            : "Passá-las a Concluído? Saem do quadro como feitas.",
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
        TextButton(
          onPressed: () => Navigator.pop(context, _OpenJobsChoice.orderOnly),
          child: const Text("Só a encomenda"),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _OpenJobsChoice.complete),
          child: const Text("Passar a Concluído"),
        ),
      ],
    );
  }
}
