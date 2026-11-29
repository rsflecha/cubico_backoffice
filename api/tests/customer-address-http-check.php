<?php
declare(strict_types=1);

// Prova por HTTP da morada da encomenda (API do PC a correr em localhost:8080):
//
//   php -S localhost:8080 -t public      (dentro de api/)
//   php tests/customer-address-http-check.php
//
// 1) GET /api/orders devolve o address_id (a morada que a Etsy mandou).
// 2) Gravar o cliente (PUT /api/customers/{id}) mantém o id da morada, e por isso a
//    encomenda continua ligada a ela. Antes de 2026-11-29 as moradas eram apagadas e
//    criadas de novo: a encomenda perdia a morada sem dar erro (ON DELETE SET NULL).
//
// A API corre noutro processo, por isso não há transação: o cliente e a encomenda de
// teste são apagados no `finally`. Imprime PASS/FAIL e sai com o número de falhas.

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
$channelId = (int) $pdo->query('SELECT id FROM channels ORDER BY id LIMIT 1')->fetchColumn();
$customerId = null;
$orderId = null;

try {
    $pdo->prepare("INSERT INTO customers (name, notes) VALUES ('Teste morada', 'customer-address-check')")->execute();
    $customerId = (int) $pdo->lastInsertId();
    $pdo->prepare("INSERT INTO addresses (customer_id, line1, postal_code, city, country) VALUES (?, 'Rua do Teste 1', '4700-000', 'Braga', 'PT')")
        ->execute([$customerId]);
    $addressId = (int) $pdo->lastInsertId();
    $number = (int) $pdo->query('SELECT COALESCE(MAX(order_number), 1000) + 1 FROM orders')->fetchColumn();
    $pdo->prepare("INSERT INTO orders (order_number, channel_id, customer_id, customer_name, address_id) VALUES (?, ?, ?, 'Teste morada', ?)")
        ->execute([$number, $channelId, $customerId, $addressId]);
    $orderId = (int) $pdo->lastInsertId();

    // 1) a encomenda traz a morada
    [$code, $orders] = call('GET', '/orders', null, $token);
    $mine = array_values(array_filter($orders, fn ($o) => ($o['id'] ?? 0) === $orderId))[0] ?? [];
    check('GET /api/orders devolve 200', $code === 200, $code);
    check('a encomenda traz o address_id', ($mine['address_id'] ?? null) === $addressId, $mine['address_id'] ?? null);

    // 2) gravar o cliente com a mesma morada (como a app faz: o id vem) mantém o id
    [$code, $saved] = call('PUT', "/customers/$customerId", [
        'name' => 'Teste morada', 'phone' => '912345678',
        'addresses' => [['id' => $addressId, 'line1' => 'Rua do Teste 1, 2.º', 'line2' => null,
            'postal_code' => '4700-000', 'city' => 'Braga', 'country' => 'PT']],
    ], $token);
    check('PUT do cliente devolve 200', $code === 200, $code);
    check('a morada mantém o id', ($saved['addresses'][0]['id'] ?? null) === $addressId, $saved['addresses'] ?? null);
    check('a morada fica com o texto novo', ($saved['addresses'][0]['line1'] ?? null) === 'Rua do Teste 1, 2.º', $saved['addresses'] ?? null);
    $still = $pdo->query("SELECT address_id FROM orders WHERE id = $orderId")->fetchColumn();
    check('a encomenda continua ligada à morada', (int) $still === $addressId, $still);

    // 3) uma morada nova (id 0) junta-se; a que não vem é apagada
    [, $saved] = call('PUT', "/customers/$customerId", [
        'name' => 'Teste morada',
        'addresses' => [['id' => 0, 'line1' => 'Avenida Nova 5', 'line2' => null,
            'postal_code' => '1000-001', 'city' => 'Lisboa', 'country' => 'PT']],
    ], $token);
    $lines = array_column($saved['addresses'] ?? [], 'line1');
    check('morada nova criada e a antiga apagada', $lines === ['Avenida Nova 5'], $lines);

    // 4) um id de outro cliente não se apanha: entra como morada nova deste
    $other = (int) $pdo->query("SELECT id FROM addresses WHERE customer_id <> $customerId ORDER BY id LIMIT 1")->fetchColumn();
    if ($other > 0) {
        $otherLine = $pdo->query("SELECT line1 FROM addresses WHERE id = $other")->fetchColumn();
        call('PUT', "/customers/$customerId", [
            'name' => 'Teste morada',
            'addresses' => [['id' => $other, 'line1' => 'Roubada 1', 'line2' => null,
                'postal_code' => '1000-001', 'city' => 'Lisboa', 'country' => 'PT']],
        ], $token);
        $after = $pdo->query("SELECT line1 FROM addresses WHERE id = $other")->fetchColumn();
        check('a morada de outro cliente fica igual', $after === $otherLine, $after);
    }
} finally {
    if ($orderId !== null) {
        $pdo->prepare('DELETE FROM orders WHERE id = ?')->execute([$orderId]);
    }
    if ($customerId !== null) {
        $pdo->prepare('DELETE FROM customers WHERE id = ?')->execute([$customerId]); // as moradas vão em cascata
    }
}

echo $failures === 0 ? "\nTudo bem.\n" : "\n$failures falha(s).\n";
exit($failures);
