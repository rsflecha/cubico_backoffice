<?php
declare(strict_types=1);

// Prova das compras a fornecedores (src/supplier_purchases.php), na linha de comandos:
//
//   php api/tests/supplier-purchases-check.php
//
// Corre tudo dentro de uma transação e acaba SEMPRE em rollBack(): a base fica igual.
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

/** Chama $fn e devolve a mensagem da InvalidArgumentException, ou null se não lançou. */
function thrownMessage(callable $fn): ?string
{
    try {
        $fn();
    } catch (InvalidArgumentException $e) {
        return $e->getMessage();
    }
    return null;
}

/** Os campos de preço do filamento, como números. */
function filamentCard(PDO $pdo, int $id): array
{
    $r = $pdo->query("SELECT paid_price, shipping_cost, spools_in_order FROM filaments WHERE id = $id")->fetch();
    return ['paid_price' => (float) $r['paid_price'], 'shipping_cost' => (float) $r['shipping_cost'], 'spools_in_order' => (int) $r['spools_in_order']];
}

/** Uma linha de filamento para o $data. */
function fLine(int $filamentId, int $qty, float $price, ?int $id = null): array
{
    return ['id' => $id, 'kind' => 'filament', 'filament_id' => $filamentId, 'component_id' => null,
        'description' => null, 'quantity' => $qty, 'unit_price' => $price];
}

/** Os movimentos de compra/anulação de um filamento, do mais antigo para o mais recente. */
function movementsOf(PDO $pdo, int $filamentId): array
{
    return $pdo->query("SELECT * FROM filament_movements WHERE filament_id = $filamentId ORDER BY id")->fetchAll();
}

$pdo = db();
$pdo->beginTransaction();

try {
    // Filamentos F e G de teste, componente C (valores fixos, só dentro desta transação).
    $ids = $pdo->query('SELECT id FROM filaments WHERE is_active = 1 ORDER BY id LIMIT 2')->fetchAll(PDO::FETCH_COLUMN);
    while (count($ids) < 2) {
        // Falta um filamento? Cria-se um de teste (desaparece com o rollback).
        $pdo->exec("INSERT INTO filaments (material, color_name, list_price, paid_price) VALUES ('PLA', 'Teste compras', 10, 10)");
        $ids[] = $pdo->lastInsertId();
    }
    [$F, $G] = [(int) $ids[0], (int) $ids[1]];
    foreach ([$F, $G] as $fid) {
        $pdo->prepare('UPDATE filaments SET spool_weight_g = 1000, paid_price = 11, shipping_cost = 1, spools_in_order = 3 WHERE id = ?')->execute([$fid]);
        $pdo->prepare('DELETE FROM filament_movements WHERE filament_id = ?')->execute([$fid]);
    }
    $pdo->prepare("INSERT INTO components (name, kind, pack_price, units_per_pack, stock_qty) VALUES ('Teste compras', 'component', 3, 50, 10)")->execute();
    $C = (int) $pdo->lastInsertId();

    // splitShipping
    check('shipping split proportional', splitShipping(17, [40, 300]) === [2.0, 15.0], splitShipping(17, [40, 300]));
    check('shipping split sums exactly', splitShipping(10, [5, 5, 5]) === [3.33, 3.33, 3.34], splitShipping(10, [5, 5, 5]));
    check('shipping split zero values', splitShipping(4, [0]) === [4.0], splitShipping(4, [0]));

    // Compra A: filamento + equipamento
    $A = createSupplierPurchase([
        'supplier' => 'Bambu', 'purchase_date' => '2026-01-10', 'shipping_cost' => 17, 'note' => null,
        'lines' => [
            fLine($F, 2, 20.0),
            ['id' => null, 'kind' => 'other', 'filament_id' => null, 'component_id' => null,
                'description' => 'Impressora A1', 'quantity' => 1, 'unit_price' => 300.0],
        ],
    ], null);
    $s = filamentStock($F);
    check('create filament + equipment: stock +2000 g', $s === 2000.0, $s);
    $mv = movementsOf($pdo, $F);
    check(
        'create filament + equipment: movimento spools 2, paid_price 20, shipping_cost 2',
        count($mv) === 1 && $mv[0]['movement_type'] === 'purchase' && (int) $mv[0]['spools'] === 2
            && (float) $mv[0]['paid_price'] === 20.0 && (float) $mv[0]['shipping_cost'] === 2.0
            && $mv[0]['supplier_purchase_line_id'] !== null,
        $mv
    );
    check('create filament + equipment: ficha do filamento', filamentCard($pdo, $F) === ['paid_price' => 20.0, 'shipping_cost' => 2.0, 'spools_in_order' => 2], filamentCard($pdo, $F));
    $pa = supplierPurchase($A);
    check('create filament + equipment: total 357', $pa !== null && (float) $pa['total'] === 357.0 && count($pa['lines']) === 2, $pa);

    // Compra B: mais antiga, lançada depois
    $B = createSupplierPurchase([
        'supplier' => 'Outro', 'purchase_date' => '2025-12-01', 'shipping_cost' => 0, 'note' => null,
        'lines' => [fLine($F, 1, 25.0)],
    ], null);
    $s = filamentStock($F);
    check('older purchase entered later: stock +1000', $s === 3000.0, $s);
    check('older purchase entered later keeps the newer price', filamentCard($pdo, $F)['paid_price'] === 20.0, filamentCard($pdo, $F));
    $mvB = $pdo->query("SELECT m.created_at FROM filament_movements m JOIN supplier_purchase_lines l ON l.id = m.supplier_purchase_line_id WHERE l.purchase_id = $B")->fetchColumn();
    check('past date movement', $mvB === '2025-12-01 12:00:00', $mvB);

    // Componente
    createSupplierPurchase([
        'supplier' => 'Loja', 'purchase_date' => '2026-01-12', 'shipping_cost' => 0, 'note' => null,
        'lines' => [['id' => null, 'kind' => 'component', 'filament_id' => null, 'component_id' => $C,
            'description' => null, 'quantity' => 2, 'unit_price' => 6.0]],
    ], null);
    $c = $pdo->query("SELECT stock_qty, pack_price FROM components WHERE id = $C")->fetch();
    check('component purchase: stock_qty +100 e pack_price 6', (int) $c['stock_qty'] === 110 && (float) $c['pack_price'] === 6.0, $c);

    // Editar só a linha mudada (filamento G)
    $before = filamentStock($G);
    $E = createSupplierPurchase([
        'supplier' => 'Edição', 'purchase_date' => '2026-02-01', 'shipping_cost' => 0, 'note' => null,
        'lines' => [fLine($G, 1, 20.0), fLine($G, 1, 22.0)],
    ], null);
    $lines = supplierPurchase($E)['lines'];
    $l1 = (int) $lines[0]['id'];
    $l2 = (int) $lines[1]['id'];
    updateSupplierPurchase($E, [
        'supplier' => 'Edição', 'purchase_date' => '2026-02-01', 'shipping_cost' => 0, 'note' => null,
        'lines' => [fLine($G, 1, 20.0, $l1), fLine($G, 2, 22.0, $l2)],
    ], null);
    $mv = movementsOf($pdo, $G);
    $rev = array_values(array_filter($mv, fn($m) => $m['movement_type'] === 'reversal'));
    $pur = array_values(array_filter($mv, fn($m) => $m['movement_type'] === 'purchase'));
    check('edit changes only the changed line: 1 reversal de -1000', count($rev) === 1 && (float) $rev[0]['grams'] === -1000.0, $rev);
    check('edit changes only the changed line: 3 purchases (1 nova de +2000)', count($pur) === 3 && (float) $pur[2]['grams'] === 2000.0, $pur);
    $firstHasReversal = (int) $pdo->query("SELECT COUNT(*) FROM filament_movements WHERE reverses_id = " . (int) $pur[0]['id'])->fetchColumn();
    check('edit changes only the changed line: 1.ª linha sem reversal', $firstHasReversal === 0, $firstHasReversal);
    $s = filamentStock($G);
    check('edit changes only the changed line: stock +3000', $s - $before === 3000.0, $s - $before);

    // Apagar A
    deleteSupplierPurchase($A, null);
    $s = filamentStock($F);
    check('delete restores stock: stock F = 1000', $s === 1000.0, $s);
    $rv = $pdo->query("SELECT COUNT(*) FROM filament_movements WHERE filament_id = $F AND movement_type = 'reversal' AND grams = -2000")->fetchColumn();
    check('delete restores stock: reversal -2000', (int) $rv === 1, $rv);
    check('delete restores price: sobra a compra B', filamentCard($pdo, $F) === ['paid_price' => 25.0, 'shipping_cost' => 0.0, 'spools_in_order' => 1], filamentCard($pdo, $F));
    check('delete: a compra desapareceu', supplierPurchase($A) === null);

    // Apagar a única compra de um filamento deixa a ficha como estava
    deleteSupplierPurchase($E, null);
    $P = createSupplierPurchase([
        'supplier' => 'Única', 'purchase_date' => '2026-03-01', 'shipping_cost' => 0, 'note' => null,
        'lines' => [fLine($G, 1, 30.0)],
    ], null);
    $pdo->prepare('UPDATE filaments SET paid_price = 13, shipping_cost = 1.5, spools_in_order = 4 WHERE id = ?')->execute([$G]);
    deleteSupplierPurchase($P, null);
    check('delete only purchase keeps filament card', filamentCard($pdo, $G) === ['paid_price' => 13.0, 'shipping_cost' => 1.5, 'spools_in_order' => 4], filamentCard($pdo, $G));
    $s = filamentStock($G);
    check('delete only purchase: stock G volta a 0', $s === 0.0, $s);

    // Validação
    $base = ['supplier' => 'X', 'purchase_date' => '2026-01-01', 'shipping_cost' => 0, 'note' => null, 'lines' => [fLine($F, 1, 10.0)]];
    $m = thrownMessage(fn() => createSupplierPurchase(['purchase_date' => date('Y-m-d', strtotime('+2 days'))] + $base, null));
    check('rejects future date', $m === 'A data da compra não pode ser no futuro.', $m);
    $m = thrownMessage(fn() => createSupplierPurchase(['lines' => [fLine($F, 1, 0.0)]] + $base, null));
    check('rejects zero price', $m === 'O preço tem de ser maior que zero.', $m);
    $m = thrownMessage(fn() => createSupplierPurchase(['lines' => []] + $base, null));
    check('rejects empty lines', $m === 'A compra precisa de pelo menos uma linha.', $m);
    $m = thrownMessage(fn() => createSupplierPurchase(['lines' => [
        ['id' => null, 'kind' => 'other', 'filament_id' => null, 'component_id' => null, 'description' => '  ', 'quantity' => 1, 'unit_price' => 5.0],
    ]] + $base, null));
    check('rejects other without description', $m !== null && str_contains($m, 'descrição'), $m);
    $m = thrownMessage(fn() => createSupplierPurchase(['shipping_cost' => -1] + $base, null));
    check('rejects negative shipping', $m === 'Os portes não podem ser negativos.', $m);
    $m = thrownMessage(fn() => createSupplierPurchase(['lines' => [fLine($F, 256, 10.0)]] + $base, null));
    check('rejects 256 spools', $m === 'O número de rolos tem de estar entre 1 e 255.', $m);
    $m = thrownMessage(fn() => createSupplierPurchase(['supplier' => '   '] + $base, null));
    check('rejects empty supplier', $m !== null, $m);
    $m = thrownMessage(fn() => createSupplierPurchase(['lines' => [fLine(999999, 1, 10.0)]] + $base, null));
    check('rejects unknown filament', $m !== null, $m);
    $stockBefore = filamentStock($F);
    $m = thrownMessage(fn() => createSupplierPurchase(['lines' => [fLine($F, 1, 10.0), fLine($F, 1, 0.0)]] + $base, null));
    check('rejected purchase writes nothing', $m !== null && filamentStock($F) === $stockBefore, [$m, filamentStock($F), $stockBefore]);
    $m = thrownMessage(fn() => updateSupplierPurchase($B, ['lines' => [fLine($F, 1, 10.0, 999999)]] + $base, null));
    check('edit rejects a line id from another purchase', $m !== null, $m);
    $rt = null;
    try {
        deleteSupplierPurchase(999999, null);
    } catch (RuntimeException $e) {
        $rt = $e->getMessage();
    }
    check('delete unknown purchase: Essa compra não existe.', $rt === 'Essa compra não existe.', $rt);

    // Lista
    $list = supplierPurchases();
    check('supplierPurchases: mais recentes primeiro', count($list) >= 2 && $list[0]['purchase_date'] >= $list[1]['purchase_date'], array_column($list, 'purchase_date'));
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
