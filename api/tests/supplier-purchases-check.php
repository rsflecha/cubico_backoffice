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

    // ── Rodada de correções ──
    $pd = fn(string $supplier, string $date, float $ship, array $lines) =>
        ['supplier' => $supplier, 'purchase_date' => $date, 'shipping_cost' => $ship, 'note' => null, 'lines' => $lines];
    $countMv = fn(int $fid, string $type) => (int) $pdo->query("SELECT COUNT(*) FROM filament_movements WHERE filament_id = $fid AND movement_type = '$type'")->fetchColumn();

    // Mudar só a data: o movimento do filamento muda de data (anula + novo)
    $stock0 = filamentStock($G);
    $rev0 = $countMv($G, 'reversal');
    $pur0 = $countMv($G, 'purchase');
    $D = createSupplierPurchase($pd('Data', '2026-02-10', 0, [fLine($G, 2, 20.0)]), null);
    $dl = (int) supplierPurchase($D)['lines'][0]['id'];
    updateSupplierPurchase($D, $pd('Data', '2026-02-05', 0, [fLine($G, 2, 20.0, $dl)]), null);
    $newAt = $pdo->query("SELECT created_at FROM filament_movements WHERE filament_id = $G AND movement_type = 'purchase' ORDER BY id DESC LIMIT 1")->fetchColumn();
    check('edit date moves filament movements: 1 reversal e 1 purchase novos', $countMv($G, 'reversal') - $rev0 === 1 && $countMv($G, 'purchase') - $pur0 === 2, [$countMv($G, 'reversal') - $rev0, $countMv($G, 'purchase') - $pur0]);
    check('edit date moves filament movements: novo com a data nova', $newAt === '2026-02-05 12:00:00', $newAt);
    check('edit date moves filament movements: stock total igual', filamentStock($G) - $stock0 === 2000.0, filamentStock($G) - $stock0);

    // Mudar só os portes: as partes mudam, as linhas com parte diferente anulam e regravam
    $stock0 = filamentStock($G);
    $rev0 = $countMv($G, 'reversal');
    $pur0 = $countMv($G, 'purchase');
    $S = createSupplierPurchase($pd('Portes', '2026-02-11', 10, [fLine($G, 1, 20.0), fLine($G, 1, 20.0)]), null);
    $sl = supplierPurchase($S)['lines'];
    updateSupplierPurchase($S, $pd('Portes', '2026-02-11', 20, [fLine($G, 1, 20.0, (int) $sl[0]['id']), fLine($G, 1, 20.0, (int) $sl[1]['id'])]), null);
    $sl2 = supplierPurchase($S)['lines'];
    check('edit only shipping: partes 10 e 10', $sl2[0]['shipping_share'] === 10.0 && $sl2[1]['shipping_share'] === 10.0, $sl2);
    check('edit only shipping: 2 reversals e 4 purchases novos', $countMv($G, 'reversal') - $rev0 === 2 && $countMv($G, 'purchase') - $pur0 === 4, [$countMv($G, 'reversal') - $rev0, $countMv($G, 'purchase') - $pur0]);
    check('edit only shipping: stock total +2000', filamentStock($G) - $stock0 === 2000.0, filamentStock($G) - $stock0);

    // Componente: editar e apagar
    $cs0 = (int) $pdo->query("SELECT stock_qty FROM components WHERE id = $C")->fetchColumn();
    $cLine = fn(int $qty, ?int $id = null) => ['id' => $id, 'kind' => 'component', 'filament_id' => null, 'component_id' => $C,
        'description' => null, 'quantity' => $qty, 'unit_price' => 6.0];
    $CP = createSupplierPurchase($pd('Comp', '2026-02-12', 0, [$cLine(2)]), null);
    $cl = (int) supplierPurchase($CP)['lines'][0]['id'];
    updateSupplierPurchase($CP, $pd('Comp', '2026-02-12', 0, [$cLine(3, $cl)]), null);
    $cs = (int) $pdo->query("SELECT stock_qty FROM components WHERE id = $C")->fetchColumn();
    $ua = (int) supplierPurchase($CP)['lines'][0]['units_added'];
    check('component edit: stock_qty ajustado pela diferença (+150)', $cs - $cs0 === 150 && $ua === 150, [$cs - $cs0, $ua]);
    $pdo->prepare('UPDATE components SET stock_qty = 10 WHERE id = ?')->execute([$C]);
    deleteSupplierPurchase($CP, null);
    $cs = (int) $pdo->query("SELECT stock_qty FROM components WHERE id = $C")->fetchColumn();
    check('component delete: stock_qty -= units_added, pode ficar negativo (-140)', $cs === -140, $cs);

    // Retirar e acrescentar linhas
    $stock0 = filamentStock($G);
    $other = fn(?int $id = null) => ['id' => $id, 'kind' => 'other', 'filament_id' => null, 'component_id' => null,
        'description' => 'Mesa', 'quantity' => 1, 'unit_price' => 50.0];
    $R = createSupplierPurchase($pd('Linhas', '2026-02-13', 0, [fLine($G, 1, 20.0), $other()]), null);
    $rl = supplierPurchase($R)['lines'];
    check('edit add/remove: compra criada +1000', filamentStock($G) - $stock0 === 1000.0, filamentStock($G) - $stock0);
    updateSupplierPurchase($R, $pd('Linhas', '2026-02-13', 0, [$other((int) $rl[1]['id'])]), null);
    $left = supplierPurchase($R)['lines'];
    check('edit removes a line: stock volta ao início e fica 1 linha', filamentStock($G) - $stock0 === 0.0 && count($left) === 1 && $left[0]['kind'] === 'other', [filamentStock($G) - $stock0, $left]);
    updateSupplierPurchase($R, $pd('Linhas', '2026-02-13', 0, [$other((int) $rl[1]['id']), fLine($G, 2, 20.0)]), null);
    check('edit adds a line: stock +2000 e 2 linhas', filamentStock($G) - $stock0 === 2000.0 && count(supplierPurchase($R)['lines']) === 2, [filamentStock($G) - $stock0]);

    // retirePurchaseLine sem movimento vivo: pára e não grava nada
    $T = createSupplierPurchase($pd('Sem vivo', '2026-02-14', 0, [fLine($G, 1, 20.0)]), null);
    $tm = $pdo->query("SELECT id, grams FROM filament_movements WHERE supplier_purchase_line_id = (SELECT id FROM supplier_purchase_lines WHERE purchase_id = $T)")->fetch();
    $pdo->prepare("INSERT INTO filament_movements (filament_id, movement_type, grams, reverses_id) VALUES (?, 'reversal', ?, ?)")
        ->execute([$G, -(float) $tm['grams'], $tm['id']]);
    $mvTotal = (int) $pdo->query('SELECT COUNT(*) FROM filament_movements')->fetchColumn();
    $stockT = filamentStock($G);
    $rt = null;
    try {
        deleteSupplierPurchase($T, null);
    } catch (RuntimeException $e) {
        $rt = $e->getMessage();
    }
    check('retire without live movement: RuntimeException', $rt !== null && str_contains($rt, 'movimento de stock'), $rt);
    check(
        'retire without live movement: nada gravado',
        (int) $pdo->query('SELECT COUNT(*) FROM filament_movements')->fetchColumn() === $mvTotal
            && filamentStock($G) === $stockT && supplierPurchase($T) !== null,
        [$mvTotal, $stockT]
    );
    // ── Exceções próprias e tradução em respostas ──
    $nf = null;
    try {
        deleteSupplierPurchase(999999, null);
    } catch (Throwable $e) {
        $nf = $e;
    }
    check('delete unknown purchase throws PurchaseNotFoundException', $nf instanceof PurchaseNotFoundException, $nf ? get_class($nf) : null);
    $lg = null;
    try {
        deleteSupplierPurchase($T, null);
    } catch (Throwable $e) {
        $lg = $e;
    }
    check('retire without live movement throws PurchaseLedgerException', $lg instanceof PurchaseLedgerException, $lg ? get_class($lg) : null);

    // Desconto da compra (migração 017): só baixa o total; preços, ficha e stock ficam iguais.
    // filamento próprio, sem movimentos (os de F e G já têm anulações ligadas)
    $pdo->exec("INSERT INTO filaments (material, color_name, list_price, paid_price, spool_weight_g) VALUES ('PLA', 'Teste desconto', 10, 10, 1000)");
    $G = (int) $pdo->lastInsertId();
    $D =createSupplierPurchase([
        'supplier' => 'Com desconto', 'purchase_date' => '2026-02-01', 'shipping_cost' => 5, 'discount' => 7.5, 'note' => null,
        'lines' => [fLine($G, 2, 20.0)],
    ], null);
    $pd = supplierPurchase($D);
    check('desconto: total = 40 + 5 − 7,5 = 37,5', $pd !== null && (float) $pd['total'] === 37.5, $pd['total'] ?? null);
    check('desconto: devolvido na compra', $pd !== null && (float) $pd['discount'] === 7.5, $pd['discount'] ?? null);
    check('desconto: preço do rolo e portes da ficha iguais', filamentCard($pdo, $G) === ['paid_price' => 20.0, 'shipping_cost' => 5.0, 'spools_in_order' => 2], filamentCard($pdo, $G));
    $mv = movementsOf($pdo, $G);
    check('desconto: movimento com o preço normal', count($mv) === 1 && (float) $mv[0]['paid_price'] === 20.0 && (float) $mv[0]['shipping_cost'] === 5.0, $mv);
    updateSupplierPurchase($D, [
        'supplier' => 'Com desconto', 'purchase_date' => '2026-02-01', 'shipping_cost' => 5, 'discount' => 2, 'note' => null,
        'lines' => [fLine($G, 2, 20.0, (int) $pd['lines'][0]['id'])],
    ], null);
    $pd = supplierPurchase($D);
    check('desconto: editar muda o total', (float) $pd['total'] === 43.0 && (float) $pd['discount'] === 2.0, $pd);
    check('desconto: editar só o desconto não mexe no stock', count(movementsOf($pdo, $G)) === 1, count(movementsOf($pdo, $G)));
    $noDiscount = createSupplierPurchase([
        'supplier' => 'Sem campo', 'purchase_date' => '2026-02-02', 'shipping_cost' => 0, 'note' => null,
        'lines' => [fLine($G, 1, 10.0)],
    ], null);
    check('desconto: sem o campo conta 0', (float) supplierPurchase($noDiscount)['discount'] === 0.0, supplierPurchase($noDiscount));
    $base = ['supplier' => 'X', 'purchase_date' => '2026-02-01', 'shipping_cost' => 5, 'note' => null, 'lines' => [fLine($G, 1, 10.0)]];
    check('desconto negativo → erro', thrownMessage(fn() => cleanSupplierPurchase($base + ['discount' => -1], $pdo)) === 'O desconto não pode ser negativo.', thrownMessage(fn() => cleanSupplierPurchase($base + ['discount' => -1], $pdo)));
    check('desconto não numérico → erro', thrownMessage(fn() => cleanSupplierPurchase($base + ['discount' => 'abc'], $pdo)) === 'O desconto tem de ser um número.', null);
    check('desconto maior que o total → erro', thrownMessage(fn() => cleanSupplierPurchase($base + ['discount' => 15.01], $pdo)) === 'O desconto não pode ser maior que o total da compra.', thrownMessage(fn() => cleanSupplierPurchase($base + ['discount' => 15.01], $pdo)));
    check('desconto igual ao total → aceite', thrownMessage(fn() => cleanSupplierPurchase($base + ['discount' => 15], $pdo)) === null, null);

    $mkResp = fn() => new Slim\Psr7\Response();
    $r = supplierPurchaseGuard($mkResp(), function () { throw new PDOException('SQLSTATE[HY000]: General error: segredo'); });
    $txt = (string) $r->getBody();
    check('guard: PDOException → 500 sem SQLSTATE', $r->getStatusCode() === 500 && !str_contains($txt, 'SQLSTATE') && str_contains($txt, 'Não foi possível gravar a compra'), [$r->getStatusCode(), $txt]);
    $r = supplierPurchaseGuard($mkResp(), function () { throw new PurchaseNotFoundException('Essa compra não existe.'); });
    check('guard: não existe → 404', $r->getStatusCode() === 404, $r->getStatusCode());
    $r = supplierPurchaseGuard($mkResp(), function () { throw new PurchaseLedgerException('x'); });
    check('guard: livro incoerente → 409', $r->getStatusCode() === 409, $r->getStatusCode());
    $r = supplierPurchaseGuard($mkResp(), function () { throw new InvalidArgumentException('mau'); });
    check('guard: inválido → 422', $r->getStatusCode() === 422, $r->getStatusCode());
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
