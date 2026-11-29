<?php
declare(strict_types=1);

// Prova por HTTP das rotas das compras a fornecedores, do resumo do investimento
// e das datas dos custos fixos (API do PC a correr em localhost:8080):
//
//   php -S localhost:8080 -t public      (dentro de api/)
//   php tests/supplier-purchases-http-check.php
//
// A API corre noutro processo, por isso não há transação: o que o teste cria
// (compras, movimentos, custo fixo, colaborador) e o último preço do filamento são desfeitos no `finally`.
// Imprime PASS/FAIL por caso e sai com o número de falhas (0 = tudo bem).

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

require __DIR__ . '/../vendor/autoload.php';
Dotenv\Dotenv::createImmutable(__DIR__ . '/..')->load();
require __DIR__ . '/../src/db.php';
require __DIR__ . '/../src/helpers.php';

$failures = 0;

function check(string $name, bool $ok, mixed $got = null): void
{
    global $failures;
    if ($ok) {
        echo "PASS  $name\n";
        return;
    }
    $failures++;
    echo "FAIL  $name  (obtido: " . (is_string($got) ? $got : json_encode($got, JSON_UNESCAPED_UNICODE)) . ")\n";
}

/** Faz um pedido à API do PC; devolve [código HTTP, corpo em texto, corpo em array]. */
function call(string $method, string $path, ?array $body, ?string $token): array
{
    $headers = "Content-Type: application/json\r\n" . ($token === null ? '' : "Authorization: Bearer $token\r\n");
    $ctx = stream_context_create(['http' => [
        'method' => $method,
        'header' => $headers,
        'content' => $body === null ? '' : json_encode($body),
        'ignore_errors' => true,
    ]]);
    $raw = (string) @file_get_contents("http://localhost:8080/api$path", false, $ctx);
    $code = 0;
    if (isset($http_response_header[0]) && preg_match('/\s(\d{3})\s/', $http_response_header[0], $m)) {
        $code = (int) $m[1];
    }
    $json = json_decode($raw, true);
    return [$code, $raw, is_array($json) ? $json : []];
}

$pdo = db();
$admin = $pdo->query("SELECT * FROM users WHERE role = 'admin' AND is_active = 1 ORDER BY id LIMIT 1")->fetch();
$adminToken = makeToken($admin);

$filamentId = (int) $pdo->query('SELECT id FROM filaments WHERE is_active = 1 ORDER BY id LIMIT 1')->fetchColumn();
$maxPurchase = (int) $pdo->query('SELECT COALESCE(MAX(id), 0) FROM supplier_purchases')->fetchColumn();
$maxMovement = (int) $pdo->query('SELECT COALESCE(MAX(id), 0) FROM filament_movements')->fetchColumn();
$maxFixed = (int) $pdo->query('SELECT COALESCE(MAX(id), 0) FROM fixed_costs')->fetchColumn();
$before = $pdo->query("SELECT empty_spool_g, paid_price, shipping_cost, spools_in_order FROM filaments WHERE id = $filamentId")->fetch();

$purchase = static fn (float $price, int $qty = 2): array => [
    'supplier' => 'Teste rotas', 'purchase_date' => date('Y-m-d'), 'shipping_cost' => 3.0, 'note' => 'teste',
    'lines' => [
        ['id' => null, 'kind' => 'filament', 'filament_id' => $filamentId, 'component_id' => null,
            'description' => null, 'quantity' => $qty, 'unit_price' => $price],
        ['id' => null, 'kind' => 'other', 'filament_id' => null, 'component_id' => null,
            'description' => 'Fita', 'quantity' => 1, 'unit_price' => 5.0],
    ],
];

try {
    $pdo->prepare("DELETE FROM users WHERE email = 'compras-check@local.test'")->execute();
    $pdo->prepare("INSERT INTO users (name, email, password_hash, role) VALUES ('Teste compras', 'compras-check@local.test', ?, 'staff')")
        ->execute([password_hash(bin2hex(random_bytes(16)), PASSWORD_DEFAULT)]);
    $staffId = (int) $pdo->lastInsertId();
    $staffToken = makeToken($pdo->query("SELECT * FROM users WHERE id = $staffId")->fetch());

    // Sem sessão: 401; colaborador: 403 (nas 5 rotas novas)
    $routes = [
        ['GET', '/supplier-purchases', null],
        ['POST', '/supplier-purchases', $purchase(10.0)],
        ['PUT', '/supplier-purchases/1', $purchase(10.0)],
        ['DELETE', '/supplier-purchases/1', null],
        ['GET', '/investment-summary', null],
    ];
    foreach ($routes as [$method, $path, $payload]) {
        [$c] = call($method, $path, $payload, null);
        check("sem sessão: $method $path → 401", $c === 401, $c);
        [$c] = call($method, $path, $payload, $staffToken);
        check("colaborador: $method $path → 403", $c === 403, $c);
    }

    // Criar
    [$c, , $j] = call('POST', '/supplier-purchases', $purchase(12.5), $adminToken);
    // 2 × 12,50 + 1 × 5,00 + 3,00 de portes = 33,00
    check('POST válido: 201 com total 33', $c === 201 && abs((float) ($j['total'] ?? 0) - 33.0) < 0.005 && count($j['lines'] ?? []) === 2, [$c, $j]);
    check('a compra traz os campos', isset($j['id'], $j['supplier'], $j['purchase_date'], $j['shipping_cost'])
        && array_key_exists('note', $j)
        && isset($j['lines'][0]['kind'], $j['lines'][0]['unit_price'], $j['lines'][0]['shipping_share']), $j);
    $id = (int) ($j['id'] ?? 0);

    [$c, , $j2] = call('POST', '/supplier-purchases', $purchase(0.0), $adminToken);
    check('POST com preço 0: 422 com mensagem', $c === 422 && str_contains((string) ($j2['error'] ?? ''), 'maior que zero'), [$c, $j2]);

    // Alterar
    $edit = $j;
    $edit['lines'][0]['unit_price'] = 20.0;
    [$c, , $j3] = call('PUT', "/supplier-purchases/$id", $edit, $adminToken);
    // 2 × 20 + 5 + 3 = 48
    check('PUT: 200 com total 48', $c === 200 && abs((float) ($j3['total'] ?? 0) - 48.0) < 0.005, [$c, $j3]);
    [$c, , $j4] = call('PUT', "/supplier-purchases/$id", $purchase(0.0), $adminToken);
    check('PUT com preço 0: 422', $c === 422, [$c, $j4]);
    // Desconto (migração 017): 48 − 8 = 40; maior que o total → 422; depois volta a 0
    [$c, , $jd] = call('PUT', "/supplier-purchases/$id", ['discount' => 8] + $edit, $adminToken);
    check('PUT com desconto 8: total 40 e discount 8', $c === 200 && abs((float) ($jd['total'] ?? 0) - 40.0) < 0.005 && (float) ($jd['discount'] ?? -1) === 8.0, [$c, $jd]);
    // As apps antigas (v0.3.2 Windows e APK) não mandam o campo: o desconto gravado fica
    $noDiscount = $edit;
    unset($noDiscount['discount']);
    [$c, , $jd] = call('PUT', "/supplier-purchases/$id", $noDiscount, $adminToken);
    check('PUT sem o campo discount: mantém o desconto 8 (total 40)', $c === 200 && (float) ($jd['discount'] ?? -1) === 8.0 && abs((float) ($jd['total'] ?? 0) - 40.0) < 0.005, [$c, $jd]);
    [$c, , $jd] = call('PUT', "/supplier-purchases/$id", ['discount' => 48.01] + $edit, $adminToken);
    check('PUT com desconto maior que o total: 422', $c === 422 && ($jd['error'] ?? '') === 'O desconto não pode ser maior que o total da compra.', [$c, $jd]);
    [$c, , $jd] = call('PUT', "/supplier-purchases/$id", ['discount' => 0] + $edit, $adminToken);
    check('PUT com desconto 0: total 48', $c === 200 && abs((float) ($jd['total'] ?? 0) - 48.0) < 0.005, [$c, $jd]);
    [$c, , $j4] = call('PUT', '/supplier-purchases/99999999', $purchase(10.0), $adminToken);
    check('PUT numa compra que não existe: 404 com mensagem', $c === 404 && ($j4['error'] ?? '') === 'Essa compra não existe.', [$c, $j4]);

    // Lista
    [$c, , $list] = call('GET', '/supplier-purchases', null, $adminToken);
    $found = array_values(array_filter($list, fn ($p) => ($p['id'] ?? 0) === $id));
    check('GET lista contém a compra', $c === 200 && count($found) === 1 && abs((float) $found[0]['total'] - 48.0) < 0.005, [$c, count($list)]);

    // Resumo
    [$c, , $s] = call('GET', '/investment-summary', null, $adminToken);
    check('resumo: 200 com invested, waste, recovered_pct', $c === 200 && array_key_exists('invested', $s) && array_key_exists('waste', $s) && array_key_exists('recovered_pct', $s), [$c, array_keys($s)]);

    // Stock: só filamentos com movimentos
    [$c, , $stocks] = call('GET', '/filaments/stock', null, $adminToken);
    $ids = array_map(fn ($r) => (int) ($r['filament_id'] ?? 0), $stocks);
    $withMov = array_map('intval', $pdo->query('SELECT DISTINCT filament_id FROM filament_movements')->fetchAll(PDO::FETCH_COLUMN));
    check('stock lista só filamentos com movimentos', $c === 200 && in_array($filamentId, $ids, true) && array_diff($ids, $withMov) === [], [$c, array_diff($ids, $withMov)]);

    // Apagar
    [$c] = call('DELETE', "/supplier-purchases/$id", null, $adminToken);
    check('DELETE: 204', $c === 204, $c);
    [$c, , $j5] = call('PUT', "/supplier-purchases/$id", $purchase(10.0), $adminToken);
    check('PUT depois de apagar: 404', $c === 404, [$c, $j5]);
    [$c] = call('DELETE', "/supplier-purchases/$id", null, $adminToken);
    check('DELETE de novo: 404', $c === 404, $c);

    // Rota antiga
    [$c, , $j6] = call('POST', "/filaments/$filamentId/purchases", ['spools' => 1, 'paid_price' => 15, 'shipping_cost' => 0], $adminToken);
    check('rota antiga: 410 com mensagem', $c === 410 && ($j6['error'] ?? '') === 'As compras registam-se agora em Custos e preços → Compras a fornecedores.', [$c, $j6]);

    // Custos fixos com datas
    $fixed = ['name' => 'Teste datas', 'monthly_value' => 5];
    [$c, , $f] = call('POST', '/fixed-costs', $fixed + ['start_month' => '2026-05', 'end_month' => '2026-03'], $adminToken);
    check('custo fixo com fim antes do início: 422 com mensagem', $c === 422 && ($f['error'] ?? '') === 'O mês de fim não pode ser antes do mês de início.', [$c, $f]);
    [$c, , $f] = call('POST', '/fixed-costs', $fixed, $adminToken);
    check('custo fixo sem start_month: 422', $c === 422, [$c, $f]);
    [$c, , $f] = call('POST', '/fixed-costs', $fixed + ['start_month' => 'maio'], $adminToken);
    check('custo fixo com mês inválido: 422 «formato AAAA-MM»', $c === 422 && ($f['error'] ?? '') === 'O mês tem de ser no formato AAAA-MM.', [$c, $f]);
    [$c, , $f] = call('POST', '/fixed-costs', $fixed + ['start_month' => '2026-05-17', 'end_month' => null, 'dates_confirmed' => true], $adminToken);
    check('custo fixo válido: 201, mês no dia 1, sem fim, confirmado',
        $c === 201 && ($f['start_month'] ?? '') === '2026-05-01' && array_key_exists('end_month', $f) && $f['end_month'] === null && ($f['dates_confirmed'] ?? null) === true, [$c, $f]);
    $fixedId = (int) ($f['id'] ?? 0);
    [$c, , $f] = call('PUT', "/fixed-costs/$fixedId", ['end_month' => '2026-08'], $adminToken);
    check('custo fixo PUT end_month: 200 e 2026-08-01', $c === 200 && ($f['end_month'] ?? '') === '2026-08-01', [$c, $f]);
    [$c, , $f] = call('PUT', "/fixed-costs/$fixedId", ['end_month' => '2026-02'], $adminToken);
    check('custo fixo PUT com fim antes do início: 422', $c === 422, [$c, $f]);
    [$c, , $list] = call('GET', '/fixed-costs', null, $adminToken);
    $row = array_values(array_filter($list, fn ($r) => ($r['id'] ?? 0) === $fixedId))[0] ?? null;
    check('GET custos fixos traz as datas', $c === 200 && $row !== null && ($row['start_month'] ?? '') === '2026-05-01' && ($row['dates_confirmed'] ?? null) === true, $row);
} catch (Throwable $e) {
    $failures++;
    echo 'FAIL  exceção: ' . get_class($e) . ': ' . $e->getMessage() . "\n";
} finally {
    // Só a limpeza do teste, na base do PC.
    // Os estornos apontam para o movimento que desfazem (reverses_id): largar essa ligação antes de apagar.
    $pdo->prepare('UPDATE filament_movements SET reverses_id = NULL WHERE id > ?')->execute([$maxMovement]);
    $pdo->prepare('DELETE FROM filament_movements WHERE id > ?')->execute([$maxMovement]);
    $pdo->prepare('DELETE FROM supplier_purchases WHERE id > ?')->execute([$maxPurchase]);
    $pdo->prepare('DELETE FROM fixed_costs WHERE id > ?')->execute([$maxFixed]);
    $pdo->prepare('UPDATE filaments SET empty_spool_g = ?, paid_price = ?, shipping_cost = ?, spools_in_order = ? WHERE id = ?')
        ->execute([$before['empty_spool_g'], $before['paid_price'], $before['shipping_cost'], $before['spools_in_order'], $filamentId]);
    $pdo->prepare("DELETE FROM users WHERE email = 'compras-check@local.test'")->execute();
}

echo $failures === 0 ? "\nTudo bem.\n" : "\n$failures falha(s).\n";
exit($failures);
