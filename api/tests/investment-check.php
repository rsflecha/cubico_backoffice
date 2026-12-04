<?php
declare(strict_types=1);

// Prova das contas do investimento (src/investment.php), na linha de comandos:
//
//   php api/tests/investment-check.php
//
// Os testes do resumo são DELTAS (lê antes, mexe, lê depois), por isso não dependem dos
// dados que já existam. Corre dentro de uma transação e acaba SEMPRE em rollBack().
// Imprime PASS/FAIL por caso e sai com o número de falhas (0 = tudo bem).

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

require __DIR__ . '/../vendor/autoload.php';
Dotenv\Dotenv::createImmutable(__DIR__ . '/..')->load();
require __DIR__ . '/../src/db.php';
require __DIR__ . '/../src/helpers.php';
require __DIR__ . '/../src/stock.php';
require __DIR__ . '/../src/supplier_purchases.php';
require __DIR__ . '/../src/investment.php';

$failures = 0;

/** Regista um caso: PASS se $ok, senão FAIL com o que se obteve. */
function check(string $name, bool $ok, mixed $got = null): void
{
    global $failures;
    if ($ok) {
        echo "PASS  $name\n";
        return;
    }
    $failures++;
    echo "FAIL  $name  (obtido: " . json_encode($got) . ")\n";
}

/** Igualdade de decimais, com tolerância de meio cêntimo. */
function near(?float $a, float $b): bool
{
    return $a !== null && abs($a - $b) < 0.005;
}

// Meses pagos
check('months full period', monthsPaid('2026-03-01', null, '2026-01-01', '2026-11-01') === 9, monthsPaid('2026-03-01', null, '2026-01-01', '2026-11-01'));
check('months clipped by period start', monthsPaid('2025-06-01', '2026-02-01', '2026-01-01', '2026-11-01') === 2, monthsPaid('2025-06-01', '2026-02-01', '2026-01-01', '2026-11-01'));
check('months ended before period', monthsPaid('2025-01-01', '2025-06-01', '2026-01-01', '2026-11-01') === 0, monthsPaid('2025-01-01', '2025-06-01', '2026-01-01', '2026-11-01'));
check('months future start', monthsPaid('2026-12-01', null, '2026-01-01', '2026-11-01') === 0, monthsPaid('2026-12-01', null, '2026-01-01', '2026-11-01'));

// Desperdício
$w = wasteFigures(3000, 800, 1900, 67, 0);
check('waste ok', near($w['grams'], 300) && near($w['euros'], 6.70) && $w['reason'] === null, $w);
$w = wasteFigures(1000, 500, 700, 20, 0);
check('waste negative is null', $w['grams'] === null && $w['euros'] === null && $w['reason'] === 'negative', $w);
$w = wasteFigures(3000, 800, 1900, 67, 2);
check('waste without adjustment is null', $w['grams'] === null && $w['euros'] === null && $w['reason'] === 'missing_adjustments', $w);

$pdo = db();
$pdo->beginTransaction();

try {
    // Dois filamentos de teste, só dentro desta transação.
    $mk = function (string $color) use ($pdo): int {
        $pdo->prepare("INSERT INTO filaments (material, color_name, list_price, paid_price, spool_weight_g) VALUES ('PLA', ?, 10, 10, 1000)")->execute([$color]);
        return (int) $pdo->lastInsertId();
    };
    [$F, $G] = [$mk('Teste invest 1'), $mk('Teste invest 2')];

    // Compra A da Task 1: portes 17, F 2 × 20, impressora 300
    $before = investmentSummary('2026-11-28');
    createSupplierPurchase([
        'supplier' => 'Bambu', 'purchase_date' => '2026-01-10', 'shipping_cost' => 17, 'note' => null,
        'lines' => [
            ['id' => null, 'kind' => 'filament', 'filament_id' => $F, 'component_id' => null, 'description' => null, 'quantity' => 2, 'unit_price' => 20.0],
            ['id' => null, 'kind' => 'other', 'filament_id' => null, 'component_id' => null, 'description' => 'Impressora A1', 'quantity' => 1, 'unit_price' => 300.0],
        ],
    ], null);
    $after = investmentSummary('2026-11-28');
    $d = fn(array $a, array $b, string $k1, ?string $k2 = null) => $k2 === null ? $a[$k1] - $b[$k1] : $a[$k1][$k2] - $b[$k1][$k2];
    check('summary deltas: invested.total +357', near($d($after, $before, 'invested', 'total'), 357), $d($after, $before, 'invested', 'total'));
    check('summary deltas: invested.filament +42', near($d($after, $before, 'invested', 'filament'), 42), $d($after, $before, 'invested', 'filament'));
    check('summary deltas: invested.other +315', near($d($after, $before, 'invested', 'other'), 315), $d($after, $before, 'invested', 'other'));
    check('summary deltas: waste.bought_g +2000', near($d($after, $before, 'waste', 'bought_g'), 2000), $d($after, $before, 'waste', 'bought_g'));
    check('summary deltas: filament F sem ajuste conta como em falta', $after['waste']['filaments_missing_adjustment'] - $before['waste']['filaments_missing_adjustment'] === 1, $after['waste']);
    check('summary shape: chaves fixas', array_keys($after) === ['since', 'invested', 'sales', 'orders_profit', 'fixed_costs', 'fixed_costs_unconfirmed', 'profit', 'recovered_pct', 'waste'], array_keys($after));

    // Ajuste posterior à compra: deixa de estar em falta
    $pdo->prepare("INSERT INTO filament_movements (filament_id, movement_type, grams, created_at) VALUES (?, 'adjustment', 0, '2026-11-27 12:00:00')")->execute([$F]);
    $adj = investmentSummary('2026-11-28');
    check('adjustment after purchase clears missing', $adj['waste']['filaments_missing_adjustment'] === $before['waste']['filaments_missing_adjustment'], $adj['waste']);

    // Gasto fora das encomendas (recordWaste): o stock desce e o desperdício sobe o mesmo,
    // sem voltar a pedir acerto (o gasto não é uma compra).
    recordWaste($F, 100, 'peça para casa', null);
    $wst = investmentSummary('2026-11-28');
    check('gasto: waste.stock_g −100', near($wst['waste']['stock_g'] - $adj['waste']['stock_g'], -100), [$wst['waste'], $adj['waste']]);
    check('gasto: não volta a pedir acerto', $wst['waste']['filaments_missing_adjustment'] === $adj['waste']['filaments_missing_adjustment'], $wst['waste']);
    if ($adj['waste']['grams'] !== null) {
        check('gasto: waste.grams +100', near($wst['waste']['grams'] - $adj['waste']['grams'], 100), [$wst['waste'], $adj['waste']]);
    }

    // Compra com data antiga, gravada DEPOIS do acerto: o acerto é anterior à compra (ordem de gravação), logo em falta
    $H = $mk('Teste invest 3');
    $pdo->prepare("INSERT INTO filament_movements (filament_id, movement_type, grams, created_at) VALUES (?, 'adjustment', 0, '2026-11-27 12:00:00')")->execute([$H]);
    $m0 = investmentSummary('2026-11-28');
    createSupplierPurchase([
        'supplier' => 'Bambu', 'purchase_date' => '2026-01-05', 'shipping_cost' => 0, 'note' => null,
        'lines' => [['id' => null, 'kind' => 'filament', 'filament_id' => $H, 'component_id' => null, 'description' => null, 'quantity' => 1, 'unit_price' => 10.0]],
    ], null);
    $m1 = investmentSummary('2026-11-28');
    check('old-dated purchase recorded after adjustment counts as missing', $m1['waste']['filaments_missing_adjustment'] - $m0['waste']['filaments_missing_adjustment'] === 1, [$m0['waste'], $m1['waste']]);
    check('old-dated purchase after adjustment: waste is null', $m1['waste']['reason'] === 'missing_adjustments', $m1['waste']);

    // Acerto num filamento sem linhas de compra não mexe no stock_g do desperdício
    $J = $mk('Teste invest 4');
    $k0 = investmentSummary('2026-11-28');
    $pdo->prepare("INSERT INTO filament_movements (filament_id, movement_type, grams) VALUES (?, 'adjustment', 750)")->execute([$J]);
    $k1 = investmentSummary('2026-11-28');
    check('adjustment on never-purchased filament leaves stock_g', near($k1['waste']['stock_g'] - $k0['waste']['stock_g'], 0), [$k0['waste'], $k1['waste']]);

    // Custos fixos por confirmar
    $u0 = investmentSummary('2026-11-28');
    $pdo->exec("INSERT INTO fixed_costs (name, monthly_value, start_month, end_month, dates_confirmed) VALUES ('Teste invest por confirmar', 1, '2026-11-01', NULL, 0)");
    $u1 = investmentSummary('2026-11-28');
    check('fixed_costs_unconfirmed counts unconfirmed', isset($u1['fixed_costs_unconfirmed']) && $u1['fixed_costs_unconfirmed'] - $u0['fixed_costs_unconfirmed'] === 1, [$u0['fixed_costs_unconfirmed'] ?? null, $u1['fixed_costs_unconfirmed'] ?? null]);
    $pdo->exec("INSERT INTO fixed_costs (name, monthly_value, start_month, end_month, dates_confirmed) VALUES ('Teste invest confirmado', 1, '2026-11-01', NULL, 1)");
    $u2 = investmentSummary('2026-11-28');
    check('fixed_costs_unconfirmed ignores confirmed', ($u2['fixed_costs_unconfirmed'] ?? -1) === ($u1['fixed_costs_unconfirmed'] ?? -2), [$u1['fixed_costs_unconfirmed'] ?? null, $u2['fixed_costs_unconfirmed'] ?? null]);

    // Encomenda com uma variante: 30 g de F + 10 g de G, grams_color_2 = 10; 2 unidades
    $pdo->exec("INSERT INTO products (name, base_sku, status) VALUES ('Teste invest', 'CD3-TST-INV', 'draft')");
    $P = (int) $pdo->lastInsertId();
    $pdo->prepare("INSERT INTO variants (product_id, name, sku, sale_price, grams_color_2) VALUES (?, 'Teste', 'CD3-TST-INV-01', 10, 10)")->execute([$P]);
    $V = (int) $pdo->lastInsertId();
    $pdo->prepare('INSERT INTO variant_filaments (variant_id, filament_id, grams) VALUES (?, ?, 30), (?, ?, 10)')->execute([$V, $F, $V, $G]);
    $chan = (int) $pdo->query('SELECT id FROM channels ORDER BY id LIMIT 1')->fetchColumn();
    $num = (int) $pdo->query('SELECT COALESCE(MAX(order_number), 0) + 1 FROM orders')->fetchColumn();

    $s0 = investmentSummary('2026-11-28');
    $pdo->prepare("INSERT INTO orders (order_number, channel_id, customer_name, status, shipping_charged, shipping_paid) VALUES (?, ?, 'Teste invest', 'pending', 3, 2)")->execute([$num, $chan]);
    $O = (int) $pdo->lastInsertId();
    // 2 × 10 € − 1 de desconto + 3 de portes cobrados = 22 de vendas; custo 2 × 4 + 0,50 de taxa + 2 de portes = 10,50
    $pdo->prepare('INSERT INTO order_lines (order_id, variant_id, quantity, unit_price, discount, unit_cost, channel_fee) VALUES (?, ?, 2, 10, 1, 4, 0.5)')->execute([$O, $V]);
    $s1 = investmentSummary('2026-11-28');
    check('summary sold grams once', near($s1['waste']['sold_g'] - $s0['waste']['sold_g'], 80), $s1['waste']['sold_g'] - $s0['waste']['sold_g']);
    check('summary sales: 22', near($s1['sales'] - $s0['sales'], 22), $s1['sales'] - $s0['sales']);
    check('summary orders_profit: 22 - 10,50', near($s1['orders_profit'] - $s0['orders_profit'], 11.5), $s1['orders_profit'] - $s0['orders_profit']);
    check('summary profit = orders_profit - fixed_costs', near($s1['profit'], $s1['orders_profit'] - $s1['fixed_costs']), $s1);

    // Cancelada: volta ao valor de antes
    $pdo->prepare("UPDATE orders SET status = 'cancelled' WHERE id = ?")->execute([$O]);
    $s2 = investmentSummary('2026-11-28');
    check('summary cancelled order counts zero: sales', near($s2['sales'], $s0['sales']), [$s2['sales'], $s0['sales']]);
    check('summary cancelled order counts zero: orders_profit', near($s2['orders_profit'], $s0['orders_profit']), [$s2['orders_profit'], $s0['orders_profit']]);
    check('summary cancelled order counts zero: sold_g', near($s2['waste']['sold_g'], $s0['waste']['sold_g']), [$s2['waste']['sold_g'], $s0['waste']['sold_g']]);

    // Só F tem compra; G (vendido em 10 g) não tem nenhuma
    check('summary: filamento vendido sem compra', $s1['waste']['filaments_sold_without_purchase'] - $s0['waste']['filaments_sold_without_purchase'] === 1, [$s1['waste'], $s0['waste']]);
    check('summary: encomenda cancelada não conta filamento vendido sem compra', $s2['waste']['filaments_sold_without_purchase'] === $s0['waste']['filaments_sold_without_purchase'], $s2['waste']);

    // Desconto (migração 017): sai do total investido e aparece à parte; os tipos não mudam.
    // Fica no fim: a compra nova mexeria nas contagens dos casos acima.
    $x0 = investmentSummary('2026-11-28');
    createSupplierPurchase([
        'supplier' => 'Com desconto', 'purchase_date' => '2026-01-11', 'shipping_cost' => 0, 'discount' => 4, 'note' => null,
        'lines' => [['id' => null, 'kind' => 'filament', 'filament_id' => $mk('Teste invest desconto'), 'component_id' => null, 'description' => null, 'quantity' => 1, 'unit_price' => 20.0]],
    ], null);
    $x1 = investmentSummary('2026-11-28');
    check('desconto: invested.filament +20 (preço normal)', near($d($x1, $x0, 'invested', 'filament'), 20), $d($x1, $x0, 'invested', 'filament'));
    check('desconto: invested.discount +4', near(($x1['invested']['discount'] ?? 0) - ($x0['invested']['discount'] ?? 0), 4), $x1['invested']);
    check('desconto: invested.total +16', near($d($x1, $x0, 'invested', 'total'), 16), $d($x1, $x0, 'invested', 'total'));
} catch (Throwable $e) {
    $failures++;
    echo 'FAIL  exceção: ' . get_class($e) . ': ' . $e->getMessage() . "\n";
} finally {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
}

echo $failures === 0 ? "\nTudo bem.\n" : "\n$failures falha(s).\n";
exit($failures);
