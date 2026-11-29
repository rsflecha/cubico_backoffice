<?php
declare(strict_types=1);

// "Investimento e retorno": quanto se gastou em compras a fornecedores (migração 016), quanto
// já voltou em lucro (encomendas menos custos fixos) e quanto filamento se perdeu pelo caminho.
// Aqui vivem só as contas; a rota chama investmentSummary() e devolve o resultado tal como está.
// As regras de vendas e lucro são as de app/lib/features/orders/domain/order.dart:
// encomendas canceladas contam 0; total = Σ(quantidade × preço − desconto) + portes cobrados;
// custo = Σ quantidade × custo + Σ taxa do canal + portes pagos.

/**
 * Quantos meses (inclusive) se pagou um custo fixo dentro do período.
 * Todas as datas são 'AAAA-MM-01'. Conta de max(início, início do período)
 * até min(fim ?? atual, atual); se o intervalo for ao contrário, 0.
 */
function monthsPaid(string $start, ?string $end, string $periodStart, string $current): int
{
    $from = max($start, $periodStart);       // 'AAAA-MM-DD' compara-se bem como texto
    $to = min($end ?? $current, $current);

    $months = ((int) substr($to, 0, 4) - (int) substr($from, 0, 4)) * 12
        + ((int) substr($to, 5, 2) - (int) substr($from, 5, 2)) + 1;
    return max(0, $months);
}

/**
 * Desperdício de filamento: o que se comprou, menos o que está em stock, menos o que foi vendido.
 * Só é um número de confiança se todos os filamentos comprados tiveram um acerto (pesagem)
 * depois da última compra, e se a conta não der negativa.
 *
 * @return array{grams: ?float, euros: ?float, reason: ?string}
 */
function wasteFigures(float $boughtG, float $stockG, float $soldG, float $boughtValue, int $missingAdjustments): array
{
    if ($missingAdjustments > 0) {
        return ['grams' => null, 'euros' => null, 'reason' => 'missing_adjustments'];
    }
    $grams = $boughtG - $stockG - $soldG;
    if ($grams < 0) {
        return ['grams' => null, 'euros' => null, 'reason' => 'negative'];
    }
    $euros = $boughtG > 0 ? $grams * $boughtValue / $boughtG : 0.0;
    return ['grams' => round($grams, 2), 'euros' => round($euros, 2), 'reason' => null];
}

/** Um número vindo do SQL (SUM pode dar null ou texto) como float. */
function sqlFloat(mixed $value): float
{
    return $value === null || $value === false ? 0.0 : (float) $value;
}

/**
 * O resumo completo. $today = 'AAAA-MM-DD' (a rota passa date('Y-m-d')).
 * Forma fixa, usada pela app: ver o documento de decisões (secção 5.5).
 */
function investmentSummary(string $today): array
{
    $pdo = db();

    // Desde quando: a compra mais antiga; sem compras, a encomenda mais antiga; senão nada.
    $since = $pdo->query('SELECT MIN(purchase_date) FROM supplier_purchases')->fetchColumn();
    if ($since === false || $since === null) {
        $since = $pdo->query('SELECT DATE(MIN(created_at)) FROM orders')->fetchColumn();
    }
    $since = ($since === false || $since === null) ? null : (string) $since;

    // Investido, por tipo de linha: quantidade × preço + parte dos portes.
    $invested = ['total' => 0.0, 'filament' => 0.0, 'component' => 0.0, 'other' => 0.0, 'discount' => 0.0];
    $rows = $pdo->query('SELECT kind, SUM(quantity * unit_price + shipping_share) AS v FROM supplier_purchase_lines GROUP BY kind')->fetchAll();
    foreach ($rows as $r) {
        $invested[(string) $r['kind']] = round(sqlFloat($r['v']), 2);
    }
    // Os descontos do vendedor (migração 017) saem do total, à parte: os tipos ficam pelo preço das linhas.
    $invested['discount'] = round(sqlFloat($pdo->query('SELECT SUM(discount) FROM supplier_purchases')->fetchColumn()), 2);
    $invested['total'] = round($invested['filament'] + $invested['component'] + $invested['other'] - $invested['discount'], 2);

    // Vendas e lucro das encomendas (todas, menos as canceladas).
    $lines = $pdo->query(
        "SELECT SUM(l.quantity * l.unit_price - l.discount) AS items,
                SUM(l.quantity * l.unit_cost + l.channel_fee) AS cost
           FROM order_lines l JOIN orders o ON o.id = l.order_id
          WHERE o.status <> 'cancelled'"
    )->fetch();
    $ships = $pdo->query("SELECT SUM(shipping_charged) AS charged, SUM(shipping_paid) AS paid FROM orders WHERE status <> 'cancelled'")->fetch();
    $sales = round(sqlFloat($lines['items']) + sqlFloat($ships['charged']), 2);
    $ordersProfit = round($sales - sqlFloat($lines['cost']) - sqlFloat($ships['paid']), 2);

    // Custos fixos: valor mensal × meses pagos desde `since`.
    $fixed = 0.0;
    if ($since !== null) {
        $periodStart = substr($since, 0, 7) . '-01';
        $current = substr($today, 0, 7) . '-01';
        foreach ($pdo->query('SELECT monthly_value, start_month, end_month FROM fixed_costs')->fetchAll() as $c) {
            $fixed += (float) $c['monthly_value']
                * monthsPaid((string) $c['start_month'], $c['end_month'] === null ? null : (string) $c['end_month'], $periodStart, $current);
        }
    }
    $fixed = round($fixed, 2);
    // Custos fixos com datas por confirmar entram na conta com o mês da migração: avisar na app.
    $fixedUnconfirmed = (int) $pdo->query('SELECT COUNT(*) FROM fixed_costs WHERE dates_confirmed = 0')->fetchColumn();
    $profit = round($ordersProfit - $fixed, 2);
    $recovered = $invested['total'] > 0 ? round($profit / $invested['total'] * 100, 1) : 0.0;

    // Desperdício de filamento.
    $buy = $pdo->query(
        "SELECT SUM(grams) AS g, SUM(quantity * unit_price + shipping_share) AS v
           FROM supplier_purchase_lines WHERE kind = 'filament'"
    )->fetch();
    $boughtG = sqlFloat($buy['g']);
    $boughtValue = sqlFloat($buy['v']);
    // Só o stock dos filamentos que têm linhas de compra: um acerto num filamento nunca comprado
    // (passo 2) somava gramas que não estão em bought_g e escondia desperdício.
    $stockG = sqlFloat($pdo->query(
        "SELECT SUM(grams) FROM filament_movements
          WHERE filament_id IN (SELECT filament_id FROM supplier_purchase_lines WHERE kind = 'filament' AND filament_id IS NOT NULL)"
    )->fetchColumn());
    // Gramas vendidas: só variant_filaments (o grams_color_2 já lá está incluído; somá-lo contava a Cor 2 a dobrar).
    $soldG = sqlFloat($pdo->query(
        "SELECT SUM(l.quantity * vf.grams)
           FROM order_lines l
           JOIN orders o ON o.id = l.order_id AND o.status <> 'cancelled'
           JOIN variant_filaments vf ON vf.variant_id = l.variant_id"
    )->fetchColumn());

    // Filamentos comprados cujo último acerto não é posterior à última compra (sem acerto = em falta).
    // Compara-se a ORDEM DE GRAVAÇÃO (id), não created_at: uma compra com data antiga gravada depois
    // do acerto leva created_at = data antiga 12:00, mas continua a ser posterior ao acerto.
    // Só contam compras vivas (não anuladas) ainda ligadas a uma linha existente.
    $missing = (int) $pdo->query(
        "SELECT COUNT(*) FROM (
            SELECT l.filament_id,
                   (SELECT MAX(m.id) FROM filament_movements m
                     WHERE m.filament_id = l.filament_id AND m.movement_type = 'adjustment') AS last_adj,
                   (SELECT MAX(m.id) FROM filament_movements m
                      JOIN supplier_purchase_lines pl ON pl.id = m.supplier_purchase_line_id
                     WHERE m.filament_id = l.filament_id AND m.movement_type = 'purchase'
                       AND NOT EXISTS (SELECT 1 FROM filament_movements r WHERE r.reverses_id = m.id)) AS last_purchase
              FROM supplier_purchase_lines l
             WHERE l.kind = 'filament' AND l.filament_id IS NOT NULL
             GROUP BY l.filament_id
         ) t
         WHERE t.last_adj IS NULL OR t.last_purchase IS NULL OR t.last_adj <= t.last_purchase"
    )->fetchColumn();

    // Filamentos usados em variantes vendidas (não canceladas) que nunca tiveram uma linha de compra.
    $soldNoPurchase = (int) $pdo->query(
        "SELECT COUNT(DISTINCT vf.filament_id)
           FROM order_lines l
           JOIN orders o ON o.id = l.order_id AND o.status <> 'cancelled'
           JOIN variant_filaments vf ON vf.variant_id = l.variant_id
          WHERE NOT EXISTS (SELECT 1 FROM supplier_purchase_lines pl WHERE pl.kind = 'filament' AND pl.filament_id = vf.filament_id)"
    )->fetchColumn();

    $waste = wasteFigures($boughtG, $stockG, $soldG, $boughtValue, $missing);

    return [
        'since' => $since,
        'invested' => $invested,
        'sales' => $sales,
        'orders_profit' => $ordersProfit,
        'fixed_costs' => $fixed,
        'fixed_costs_unconfirmed' => $fixedUnconfirmed,
        'profit' => $profit,
        'recovered_pct' => $recovered,
        'waste' => [
            'bought_g' => round($boughtG, 2),
            'stock_g' => round($stockG, 2),
            'sold_g' => round($soldG, 2),
            'grams' => $waste['grams'],
            'euros' => $waste['euros'],
            'reason' => $waste['reason'],
            'filaments_missing_adjustment' => $missing,
            'filaments_sold_without_purchase' => $soldNoPurchase,
        ],
    ];
}
