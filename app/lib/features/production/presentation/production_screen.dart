import 'dart:async';
import 'package:cubico_backoffice/app/theme.dart';
import 'package:cubico_backoffice/core/formatting.dart';
import 'package:cubico_backoffice/features/costs/domain/filament.dart';
import 'package:cubico_backoffice/features/costs/presentation/costs_providers.dart';
import 'package:cubico_backoffice/features/products/domain/product.dart';
import 'package:cubico_backoffice/features/orders/presentation/orders_providers.dart';
import 'package:cubico_backoffice/features/production/domain/print_job.dart';
import 'package:cubico_backoffice/features/production/presentation/production_providers.dart';
import 'package:cubico_backoffice/features/products/domain/variant.dart';
import 'package:cubico_backoffice/features/products/presentation/products_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// O nome de cada coluna.
extension _StatusLabel on PrintJobStatus {
  String get label => switch (this) {
    PrintJobStatus.queued => "Por imprimir",
    PrintJobStatus.printing => "A imprimir",
    PrintJobStatus.postProcessing => "Pós-processamento",
    PrintJobStatus.done => "Concluído",
  };
}

class ProductionScreen extends ConsumerWidget {
  const ProductionScreen({super.key});

  /// Move a tarefa para uma coluna (qualquer uma, para a frente ou para trás).
  Future<void> _moveTo(WidgetRef ref, PrintJob job, PrintJobStatus status) async {
    if (job.status == status) return;
    final now = DateTime.now();
    await ref
        .read(printJobRepositoryProvider)
        .update(
          job.copyWith(
            status: status,
            // volta a "Por imprimir": apaga as horas
            startedAt: status == PrintJobStatus.queued
                ? null
                : status == PrintJobStatus.printing
                ? now
                : job.startedAt ?? now,
            finishedAt: status == PrintJobStatus.queued || status == PrintJobStatus.printing
                ? null
                : job.finishedAt ?? now,
          ),
        );

    // se a tarefa é de uma encomenda, acerta o estado dela
    final orderId = job.orderId;
    if (orderId != null) {
      await ref.read(productionServiceProvider).syncOrder(orderId);
      ref.invalidate(ordersProvider);
    }
    ref.invalidate(printJobsProvider);
  }

  /// O botão →: passa para a coluna seguinte.
  Future<void> _advance(WidgetRef ref, PrintJob job) async {
    final next = job.nextStatus;
    if (next != null) await _moveTo(ref, job, next);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref.watch(printJobsProvider);
    final variants = ref.watch(allVariantsProvider).value ?? <Variant>[];
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1100;
    final isTablet = !isWide && width >= 600;

    return Scaffold(
      appBar: AppBar(title: const Text("Produção")),
      body: jobs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text("Erro: $error")),
        data: (list) {
          // «Concluído» mostra só as das últimas 24 horas; as outras ficam gravadas, fora do quadro
          final done = recentlyDone(list, DateTime.now());
          final hiddenDone = list.where((j) => j.status == PrintJobStatus.done).length - done.length;
          final columns = [
            for (final status in PrintJobStatus.values)
              _column(
                context,
                ref,
                status,
                status == PrintJobStatus.done ? done : list.where((j) => j.status == status).toList(),
                variants,
                hidden: status == PrintJobStatus.done ? hiddenDone : 0,
              ),
          ];

          // a primeira tarefa a imprimir (se houver)
          final printing = list.where((j) => j.status == PrintJobStatus.printing).firstOrNull;
          final printingVariant = variants.where((v) => v.id == printing?.variantId).firstOrNull;

          final banner = _PrintingBanner(
            // a key muda quando muda a tarefa a imprimir, e o cartão recomeça
            key: ValueKey(printing?.id),
            job: printing,
            onFinished: printing == null ? null : () => _moveTo(ref, printing, PrintJobStatus.postProcessing),
            title:
                printingVariant?.titleWith(
                  (ref.watch(productsProvider).value ?? [])
                      .where((p) => p.id == printingVariant.productId)
                      .firstOrNull
                      ?.name,
                ) ??
                "",
          );

          // PC: 4 colunas lado a lado. iPad: 2 por linha, em grelha. Telemóvel: umas por baixo das outras.
          final Widget board;
          if (isWide) {
            board = SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < columns.length; i++) ...[
                    if (i > 0) const SizedBox(width: 16),
                    Expanded(child: columns[i]),
                  ],
                ],
              ),
            );
          } else if (isTablet) {
            // no iPad ao alto cabiam 2 colunas e meia de 280 px: a 3.ª ficava cortada e
            // nada dizia que dava para deslizar. Em grelha 2×2 vê-se tudo sem deslizar.
            board = SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  for (var i = 0; i < columns.length; i += 2) ...[
                    if (i > 0) const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: columns[i]),
                        const SizedBox(width: 12),
                        Expanded(child: i + 1 < columns.length ? columns[i + 1] : const SizedBox()),
                      ],
                    ),
                  ],
                ],
              ),
            );
          } else {
            // telemóvel: antes as colunas deslizavam para o lado e as outras ficavam escondidas.
            // Agora vai tudo para baixo, com a largura toda, e o cartão da impressora desliza junto.
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                banner,
                for (final column in columns) ...[const SizedBox(height: 12), column],
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(padding: const EdgeInsets.fromLTRB(24, 24, 24, 0), child: banner),
              Expanded(child: board),
            ],
          );
        },
      ),
    );
  }

  /// Uma coluna do quadro: aceita cartões largados, e mostra título, contagem e cartões.
  Widget _column(
    BuildContext context,
    WidgetRef ref,
    PrintJobStatus status,
    List<PrintJob> jobs,
    List<Variant> variants, {
    int hidden = 0, // as concluídas há mais de 24 horas, que já não aparecem
  }) {
    return DragTarget<PrintJob>(
      // só aceita tarefas que venham de OUTRA coluna
      onWillAcceptWithDetails: (details) => details.data.status != status,
      onAcceptWithDetails: (details) => _moveTo(ref, details.data, status),
      builder: (context, candidates, rejected) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          // enquanto um cartão está por cima, a coluna acende
          color: candidates.isNotEmpty
              ? AppColors.goldSurface
              : Colors.black.withValues(alpha: 0.04),
          borderRadius: AppRadius.large,
          border: Border.all(color: candidates.isNotEmpty ? AppColors.goldText : Colors.transparent, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(status.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Text("${jobs.length}"),
              ],
            ),
            const SizedBox(height: 8),
            if (jobs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text("Vazio", style: TextStyle(color: AppColors.textMuted)),
              ),
            for (final job in jobs) _card(context, ref, job, variants),
            if (hidden > 0)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  "+$hidden concluída${hidden == 1 ? "" : "s"} há mais de 1 dia",
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// O cartão de uma tarefa, que se pode arrastar para outra coluna.
  Widget _card(BuildContext context, WidgetRef ref, PrintJob job, List<Variant> variants) {
    final variant = variants.where((v) => v.id == job.variantId).firstOrNull;
    final products = ref.watch(productsProvider).value ?? [];
    final hours = job.estimatedMin ~/ 60;
    final minutes = job.estimatedMin % 60;
    final time = minutes == 0 ? "$hours h" : "$hours h $minutes";
    final isPrinting = job.status == PrintJobStatus.printing;
    // cores fixas na variante (o suporte F1): as bobines a pôr na impressora, e as gramas de cada
    final product = products.where((p) => p.id == variant?.productId).firstOrNull;
    final filaments = ref.watch(filamentsProvider).value ?? <Filament>[];
    final spools = variant == null || !(product?.hasFixedColors ?? false)
        ? ""
        : ([...variant.filaments]..sort((a, b) => b.grams.compareTo(a.grams)))
              .map((l) {
                final f = filaments.where((f) => f.id == l.filamentId).firstOrNull;
                return f == null ? null : "${f.colorName} ${gramsText(l.grams * job.quantity)}";
              })
              .whereType<String>()
              .join(" · ");

    final card = Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.large,
        side: isPrinting ? BorderSide(color: AppColors.goldText, width: 2) : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              // "Suporte F1 · Hamilton": só "Hamilton" não dizia que produto era
              variant?.titleWith(products.where((p) => p.id == variant.productId).firstOrNull?.name) ??
                  "Variante ${job.variantId}",
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text("${job.quantity} un. · $time", style: Theme.of(context).textTheme.bodySmall),
            if (spools.isNotEmpty) Text("Cores: $spools", style: Theme.of(context).textTheme.bodySmall),
            if (job.notes != null) Text(job.notes!, style: Theme.of(context).textTheme.bodySmall),
            if (isPrinting) _FinishedTag(job: job),
            const SizedBox(height: 6),
            Row(
              children: [
                if (job.orderNumber != null)
                  InkWell(
                    onTap: () => context.push("/orders/${job.orderId}"),
                    child: Text(
                      "#${job.orderNumber}",
                      style: AppTextStyles.mono.copyWith(
                        color: AppColors.goldText,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  )
                else
                  const Text("Manual", style: TextStyle(color: AppColors.textMuted)),
                const Spacer(),
                if (job.nextStatus != null)
                  IconButton(
                    tooltip: "Passar a «${job.nextStatus!.label}»",
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _advance(ref, job),
                    icon: const Icon(Icons.arrow_forward),
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    // o que fica "colado ao rato" enquanto se arrasta: o cartão, um pouco levantado
    final feedback = SizedBox(
      width: 260,
      child: Material(elevation: 8, borderRadius: AppRadius.large, child: card),
    );
    // o que fica no sítio de onde saiu: o cartão, esbatido
    final ghost = Opacity(opacity: 0.3, child: card);

    // no PC arrasta-se logo; no telemóvel é preciso manter o dedo, para não estragar o deslizar
    final isWide = MediaQuery.sizeOf(context).width >= 1100;
    return isWide
        ? Draggable<PrintJob>(data: job, feedback: feedback, childWhenDragging: ghost, child: card)
        : LongPressDraggable<PrintJob>(data: job, feedback: feedback, childWhenDragging: ghost, child: card);
  }
}

/// No cartão da coluna «A imprimir»: «Deve ter acabado» quando o tempo estimado passou.
/// Tem o seu próprio relógio (30 s) para aparecer sem ser preciso recarregar o quadro.
class _FinishedTag extends StatefulWidget {
  const _FinishedTag({required this.job});

  final PrintJob job;

  @override
  State<_FinishedTag> createState() => _FinishedTagState();
}

class _FinishedTagState extends State<_FinishedTag> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.job.shouldBeDoneAt(DateTime.now())) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
        decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: AppRadius.round),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_off_outlined, size: 14, color: scheme.onSecondaryContainer),
            const SizedBox(width: AppSpacing.xs),
            Text(
              "Deve ter acabado",
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.onSecondaryContainer),
            ),
          ],
        ),
      ),
    );
  }
}

/// O cartão escuro do topo: a tarefa a imprimir, com o progresso a avançar sozinho.
class _PrintingBanner extends StatefulWidget {
  const _PrintingBanner({super.key, required this.job, required this.title, this.onFinished});

  final PrintJob? job; // null = a impressora está livre
  final String title;

  /// Confirmar que acabou: passa a tarefa para pós-processamento.
  final VoidCallback? onFinished;

  @override
  State<_PrintingBanner> createState() => _PrintingBannerState();
}

class _PrintingBannerState extends State<_PrintingBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // de 30 em 30 segundos, redesenha para o progresso avançar
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel(); // sem isto, o relógio continuava a tocar depois de saíres do ecrã
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    const white = TextStyle(color: Colors.white);
    const muted = TextStyle(color: Colors.white70);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: AppRadius.extraLarge),
      child: job == null
          ? const Text("Bambu Lab A1 · livre. Arrasta uma tarefa para «A imprimir».", style: muted)
          // LayoutBuilder: diz quanto espaço o cartão tem de facto (não o ecrã inteiro)
          : LayoutBuilder(
              builder: (context, constraints) {
                final now = DateTime.now();
                final progress = job.progressAt(now);
                final left = job.minutesLeftAt(now);

                final info = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Bambu Lab A1 · a imprimir", style: muted),
                    const SizedBox(height: 4),
                    Text(widget.title, style: white.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
                    Text(job.orderNumber == null ? "Tarefa manual" : "Encomenda #${job.orderNumber}", style: muted),
                  ],
                );
                final bar = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text("${(progress * 100).round()}%", style: white.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        // Expanded: com a letra grande o texto encolhe com reticências em vez de transbordar
                        Expanded(
                          child: Text(
                            left == 0 ? "deve ter acabado" : "faltam ${left ~/ 60} h ${left % 60} min",
                            style: muted,
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      color: AppColors.gold, // no cartão escuro
                      backgroundColor: Colors.white24,
                      borderRadius: AppRadius.small,
                    ),
                    // o tempo acabou: não passa sozinha, pede um toque a confirmar
                    if (job.shouldBeDoneAt(now) && widget.onFinished != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: AppColors.ink, // texto sobre o dourado: sempre tinta
                        ),
                        onPressed: widget.onFinished,
                        icon: const Icon(Icons.check),
                        label: const Text("Passar a pós-processamento"),
                      ),
                    ],
                  ],
                );

                // estreito (telemóvel): um por baixo do outro. Antes, ficavam lado a lado e a barra
                // tinha 260 px fixos: num ecrã de 375 px o texto ficava sem espaço e partia letra a letra.
                if (constraints.maxWidth < 560) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [info, const SizedBox(height: 16), bar],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: info),
                    const SizedBox(width: 24),
                    SizedBox(width: 260, child: bar),
                  ],
                );
              },
            ),
    );
  }
}
