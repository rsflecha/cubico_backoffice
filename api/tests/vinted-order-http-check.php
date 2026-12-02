<?php
declare(strict_types=1);

// Prova por HTTP das vendas da Vinted (API do PC a correr em localhost:8080):
//
//   php -S localhost:8080 -t public      (dentro de api/)
//   php tests/vinted-order-http-check.php
//
// O cliente paga o envio à Vinted e escolhe a transportadora. Uma encomenda com o canal
// Vinted (migração 018) e a entrega 'other' («Envio pela Vinted») fica com portes cobrados
// e pagos a 0 € — mesmo que a app mande outro valor — e guarda a transportadora escolhida.
//
// A encomenda de teste é apagada no `finally`. Imprime PASS/FAIL e sai com o número de falhas.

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

/** Faz um pedido à API do PC; devolve [código HTTP, corpo em array]. */
function call(string $method, string $path, ?array $body, string $token): array
{
    $ctx = stream_context_create(['http' => [
        'method' => $method,
        'header' => "Content-Type: application/json\r\nAuthorization: Bearer $token\r\n",
        'content' => $body === null ? '' : json_encode($body),
        'ignore_errors' => true,
    ]]);
    $raw = (string) @file_get_contents("http://localhost:8080/api$path", false, $ctx);
    $code = 0;
    if (isset($http_response_header[0]) && preg_match('/\s(\d{3})\s/', $http_response_header[0], $m)) {
        $code = (int) $m[1];
    }
    $json = json_decode($raw, true);
    return [$code, is_array($json) ? $json : []];
}

$pdo = db();
$admin = $pdo->query("SELECT * FROM users WHERE role = 'admin' AND is_active = 1 ORDER BY id LIMIT 1")->fetch();
$token = makeToken($admin);
$vinted = $pdo->query("SELECT * FROM channels WHERE code = 'vinted'")->fetch();
check('o canal Vinted existe (migração 018)', (bool) $vinted, 'não existe');
check('o canal Vinted é à mão (não automático)', $vinted && !$vinted['is_automatic'], $vinted['is_automatic'] ?? null);
$variantId = (int) $pdo->query('SELECT id FROM variants ORDER BY id LIMIT 1')->fetchColumn();
$orderIds = [];

try {
    if ($vinted) {
        // envio pela Vinted, com transportadora: portes a 0 mesmo que venham 5 €
        [$code, $created] = call('POST', '/orders', [
            'channel_id' => (int) $vinted['id'],
            'customer_name' => 'Teste Vinted',
            'delivery_method' => 'other',
            'carrier_name' => '  InPost  ',
            'shipping_charged' => 5,
            'payment_status' => 'unpaid',
            'lines' => [['variant_id' => $variantId, 'quantity' => 1, 'unit_price' => 12]],
        ], $token);
        check('POST /api/orders com a Vinted devolve 201', $code === 201, $code);
        $id = (int) ($created['id'] ?? 0);
        $orderIds[] = $id;
        $row = $pdo->prepare('SELECT delivery_method, carrier_name, shipping_charged, shipping_paid FROM orders WHERE id = ?');
        $row->execute([$id]);
        $o = $row->fetch() ?: [];
        check("entrega 'other'", ($o['delivery_method'] ?? '') === 'other', $o['delivery_method'] ?? null);
        check('guarda a transportadora escolhida (sem espaços)', ($o['carrier_name'] ?? null) === 'InPost', $o['carrier_name'] ?? null);
        check('portes cobrados 0 €', (float) ($o['shipping_charged'] ?? -1) === 0.0, $o['shipping_charged'] ?? null);
        check('portes pagos 0 €', (float) ($o['shipping_paid'] ?? -1) === 0.0, $o['shipping_paid'] ?? null);

        // sem transportadora: fica vazia (não 'CTT')
        [$code, $created] = call('POST', '/orders', [
            'channel_id' => (int) $vinted['id'],
            'customer_name' => 'Teste Vinted 2',
            'delivery_method' => 'other',
            'lines' => [['variant_id' => $variantId, 'quantity' => 1, 'unit_price' => 12]],
        ], $token);
        $id = (int) ($created['id'] ?? 0);
        $orderIds[] = $id;
        $row->execute([$id]);
        $o = $row->fetch() ?: [];
        check('sem transportadora: carrier_name vazio', $code === 201 && array_key_exists('carrier_name', $o) && $o['carrier_name'] === null, $o['carrier_name'] ?? $code);

        // em mão: a transportadora que vier é ignorada (só conta no envio pela plataforma)
        [$code, $created] = call('POST', '/orders', [
            'channel_id' => (int) $vinted['id'],
            'customer_name' => 'Teste Vinted 3',
            'delivery_method' => 'hand',
            'carrier_name' => 'InPost',
            'lines' => [['variant_id' => $variantId, 'quantity' => 1, 'unit_price' => 12]],
        ], $token);
        $id = (int) ($created['id'] ?? 0);
        $orderIds[] = $id;
        $row->execute([$id]);
        $o = $row->fetch() ?: [];
        check('em mão: sem transportadora', $code === 201 && array_key_exists('carrier_name', $o) && $o['carrier_name'] === null, $o['carrier_name'] ?? $code);
    }
} finally {
    foreach (array_filter($orderIds) as $id) {
        // as tarefas de produção e o histórico vão com a encomenda (ON DELETE CASCADE)
        $pdo->prepare('DELETE FROM orders WHERE id = ?')->execute([$id]);
    }
}

echo $failures === 0 ? "\nTudo bem.\n" : "\n$failures falha(s).\n";
exit($failures);
