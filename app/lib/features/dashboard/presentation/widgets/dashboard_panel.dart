import 'package:cubico_backoffice/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Um cartão do Dashboard com título (e, à direita, uma ação opcional).
/// Todos os cartões grandes usam este, para terem o mesmo cabeçalho e a mesma margem.
class DashboardPanel extends StatelessWidget {
  const DashboardPanel({super.key, required this.title, required this.child, this.subtitle, this.trailing});

  final String title;
  final String? subtitle; // linha pequena por baixo do título
  final Widget? trailing; // ex.: «Ver todas»
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero, // o espaço entre cartões é o da grelha
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}
