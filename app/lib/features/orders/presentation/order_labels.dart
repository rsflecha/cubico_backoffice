import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/features/orders/domain/order.dart';
import 'package:material_ui/material_ui.dart';

/// Texto e cores de cada estado da encomenda, para o ecrã.
extension OrderStatusLabels on OrderStatus {
  String get label => switch (this) {
    OrderStatus.pending => "Pendente",
    OrderStatus.inProduction => "Em produção",
    OrderStatus.ready => "Pronta",
    OrderStatus.shipped => "Enviada",
    OrderStatus.delivered => "Entregue",
    OrderStatus.cancelled => "Cancelada",
  };

  /// O nome no plural, para os separadores.
  String get pluralLabel => switch (this) {
    OrderStatus.pending => "Pendentes",
    OrderStatus.inProduction => "Em produção",
    OrderStatus.ready => "Prontas",
    OrderStatus.shipped => "Enviadas",
    OrderStatus.delivered => "Entregues",
    OrderStatus.cancelled => "Canceladas",
  };

  /// O texto do botão que leva a encomenda PARA este estado.
  String get actionLabel => switch (this) {
    OrderStatus.pending => "Voltar a pendente",
    OrderStatus.inProduction => "Enviar para produção",
    OrderStatus.ready => "Marcar como pronta",
    OrderStatus.shipped => "Marcar como enviada",
    OrderStatus.delivered => "Marcar como entregue",
    OrderStatus.cancelled => "Cancelar encomenda",
  };

  /// A cor do texto da etiqueta.
  Color get color => switch (this) {
    OrderStatus.pending => AppColors.statusPending,
    OrderStatus.inProduction => AppColors.statusInProduction,
    OrderStatus.ready => AppColors.statusReady,
    OrderStatus.shipped => AppColors.statusShipped,
    OrderStatus.delivered => AppColors.statusDelivered,
    OrderStatus.cancelled => AppColors.statusCancelled,
  };
}

/// Texto e cor de cada estado de pagamento.
extension PaymentStatusLabels on PaymentStatus {
  String get label => switch (this) {
    PaymentStatus.unpaid => "Por pagar",
    PaymentStatus.paid => "Pago",
    PaymentStatus.refunded => "Reembolsado",
  };

  Color get color => switch (this) {
    PaymentStatus.unpaid => AppColors.warning,
    PaymentStatus.paid => AppColors.success,
    PaymentStatus.refunded => AppColors.textMuted,
  };
}

/// Data curta em português: "19 out".
String shortDate(DateTime date) {
  const months = [
    "jan",
    "fev",
    "mar",
    "abr",
    "mai",
    "jun",
    "jul",
    "ago",
    "set",
    "out",
    "nov",
    "dez",
  ];
  return "${date.day} ${months[date.month - 1]}";
}

/// Texto de cada forma de entrega.
extension DeliveryMethodLabels on DeliveryMethod {
  String get label => switch (this) {
    DeliveryMethod.carrier => "Transportadora",
    DeliveryMethod.hand => "Entrega em mão",
    DeliveryMethod.pickup => "Levantamento",
    DeliveryMethod.other => "Pela plataforma",
  };
}

/// Cor do lucro: verde se ganhou, vermelho se perdeu, cinzento se foi cancelada.
Color profitColor(Order o) {
  if (o.status == OrderStatus.cancelled) return AppColors.textMuted;
  return o.profit >= 0 ? AppColors.success : AppColors.danger;
}

/// Os métodos de pagamento das vendas feitas à mão (a criação e o "Marcar como pago").
const paymentMethods = ["MB WAY", "Transferência", "Dinheiro"];

/// Pode-se cancelar? Só enquanto a encomenda não saiu: pendente, em produção ou pronta.
/// (Enviada ou entregue já não; cancelada já está.)
bool canCancelOrder(Order order) => const [
      OrderStatus.pending,
      OrderStatus.inProduction,
      OrderStatus.ready,
    ].contains(order.status);
