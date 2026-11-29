import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/dashboard/domain/dashboard_insights.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:cubico_backoffice/features/orders/presentation/widgets/status_badge.dart';
import 'package:material_ui/material_ui.dart';

/// «Atividade recente»: as encomendas mexidas há menos tempo. Vem só das encomendas
/// (decisão do Rui, 2026-11-29): diz se é nova ou atualizada e o estado de agora,
/// não o que mudou (isso só com o histórico, order_events).
class RecentActivityList extends StatelessWidget {
  const RecentActivityList({
    super.key,
    required this.items,
    required this.now,
    required this.onOpen,
    this.showMoney = true,
  });

  final List<ActivityItem> items;
  final DateTime now;
  final void Function(Order order) onOpen;

  /// O colaborador não vê euros.
  final bool showMoney;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Text("Ainda não há encomendas.", style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
      );
    }

    return Column(
      children: [
        for (final item in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 18,
              backgroundColor: scheme.secondaryContainer,
              child: Icon(
                item.isNew ? Icons.add_shopping_cart : Icons.sync,
                size: 18,
                color: scheme.onSecondaryContainer,
                semanticLabel: item.isNew ? "Nova" : "Atualizada",
              ),
            ),
            title: Text(
              "#${item.order.orderNumber} · ${item.order.customerName}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              [
                item.isNew ? "Nova" : "Atualizada",
                timeAgo(item.order.updatedAt, now),
                if (showMoney) euro(item.order.total),
              ].join(" · "),
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            trailing: StatusBadge(item.order.status),
            onTap: () => onOpen(item.order),
          ),
      ],
    );
  }
}
