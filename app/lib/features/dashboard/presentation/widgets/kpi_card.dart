import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:material_ui/material_ui.dart';

/// Um cartão de número (KPI), à maneira das referências: o nome em cima, o valor grande,
/// uma linha pequena, a tendência com seta e texto, e o ícone num quadrado no canto.
/// Cores só do tema: `colorScheme` e `AppStatusColors`.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.note,
    this.trendPct,
    this.trendLabel = "vs mês passado",
    this.upIsGood = true,
    this.alert = false,
    this.negative = false,
    this.compact = false,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;

  /// Linha pequena por baixo do valor (ex.: «mês passado até dia 29: 98,20 €»).
  final String? note;

  /// Quanto mudou, em %. null = sem tendência (sem nada antes, ou não se aplica).
  final double? trendPct;
  final String trendLabel;

  /// Subir é bom (vendas) ou mau (custos)? Decide a cor da seta.
  final bool upIsGood;

  /// Cartão em alerta (ex.: há encomendas atrasadas): fundo de erro do tema.
  final bool alert;

  /// Valor negativo (prejuízo): o número fica na cor de erro.
  final bool negative;

  /// Telemóvel: ícone mais pequeno e sem a linha pequena (fica só a tendência).
  final bool compact;

  /// Tocar no cartão: abre a lista que está por trás do número. null = não abre nada
  /// (e então não tem a seta nem o efeito do toque).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final onCard = alert ? scheme.onErrorContainer : scheme.onSurface;
    final muted = alert ? scheme.onErrorContainer : scheme.onSurfaceVariant;
    final iconSize = compact ? 32.0 : 40.0;

    final content = ConstrainedBox(
        // altura mínima igual: os cartões sem tendência não ficam mais baixos que os vizinhos
        constraints: BoxConstraints(minHeight: compact ? 96 : 120),
        child: Padding(
          padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // o nome pode ir a 2 linhas («Lucro depois dos fixos»)
                    Text(label, style: theme.textTheme.bodySmall?.copyWith(color: muted), maxLines: 2),
                    const SizedBox(height: AppSpacing.xs),
                    // FittedBox: «1 234,56 €» num cartão estreito encolhe em vez de cortar
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: compact ? 20 : 24,
                          fontWeight: FontWeight.w700,
                          color: negative ? scheme.error : onCard,
                        ),
                      ),
                    ),
                    if (note != null && !compact) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(note!, style: theme.textTheme.bodySmall?.copyWith(color: muted), maxLines: 2),
                    ],
                    if (trendPct != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      _Trend(pct: trendPct!, label: compact ? null : trendLabel, upIsGood: upIsGood),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                children: [
                  // o quadrado do ícone: dourado do tema; em alerta, a cor de erro
                  Container(
                    width: iconSize,
                    height: iconSize,
                    decoration: BoxDecoration(
                      color: alert ? scheme.error : scheme.secondaryContainer,
                      borderRadius: AppRadius.medium,
                    ),
                    child: Icon(
                      icon,
                      size: iconSize * 0.55,
                      color: alert ? scheme.onError : scheme.onSecondaryContainer,
                    ),
                  ),
                  // a seta diz que o cartão abre alguma coisa
                  if (onTap != null) Icon(Icons.chevron_right, size: 20, color: muted),
                ],
              ),
            ],
          ),
        ),
      );

    return Card(
      margin: EdgeInsets.zero, // o espaço entre cartões é o da grelha
      color: alert ? scheme.errorContainer : null,
      clipBehavior: Clip.antiAlias, // o efeito do toque fica dentro dos cantos redondos
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

/// «↗ +12,5 % vs mês passado»: a seta e o sinal dizem se subiu; a cor só reforça.
class _Trend extends StatelessWidget {
  const _Trend({required this.pct, required this.label, required this.upIsGood});

  final double pct;
  final String? label;
  final bool upIsGood;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // abaixo de 0,05 % mostra-se «0,0 %»: é igual
    final flat = pct.abs() < 0.05;
    final up = pct > 0;
    final good = up == upIsGood;
    final color = flat
        ? scheme.onSurfaceVariant
        : good
        ? AppStatusColors.of(context).success
        : scheme.error;
    final sign = flat ? "" : (up ? "+" : "−");
    final text = "$sign${percentText(pct.abs())}${label == null ? "" : " $label"}";

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          flat ? Icons.trending_flat : (up ? Icons.trending_up : Icons.trending_down),
          size: 16,
          color: color,
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600),
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}
