<?php
declare(strict_types=1);

// Prova por HTTP de que o preço pago, os portes e os rolos da encomenda de um filamento
// só vêm das compras a fornecedores (API do PC a correr em localhost:8080):
//
//   php -S localhost:8080 -t public      (dentro de api/)
//   php tests/filaments-http-check.php
//
// - Criar: o preço pago começa igual ao preço normal, sem portes, 1 rolo (o que vier no pedido é ignorado).
// - Editar: esses três campos são ignorados (a v0.3.2 do Windows e da APK ainda os envia).
// O filamento criado é apagado no `finally`. Imprime PASS/FAIL e sai com o número de falhas (0 = tudo bem).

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

/** Um valor em dinheiro da resposta, como float (a API manda 20 e não 20.0). */
function num(array $row, string $key): ?float
{
    return isset($row[$key]) ? (float) $row[$key] : null;
}

$pdo = db();
$admin = $pdo->query("SELECT * FROM users WHERE role = 'admin' AND is_active = 1 ORDER BY id LIMIT 1")->fetch();
$token = makeToken($admin);
$maxFilament = (int) $pdo->query('SELECT COALESCE(MAX(id), 0) FROM filaments')->fetchColumn();

try {
    // criar com preço pago, portes e rolos: são ignorados
    [$c, $f] = call('POST', '/filaments', [
        'material' => 'PLA', 'brand' => 'Teste', 'color_name' => 'Teste preço', 'spool_weight_g' => 1000,
        'list_price' => 20.0, 'paid_price' => 9.0, 'shipping_cost' => 4.0, 'spools_in_order' => 3,
    ], $token);
    $id = (int) ($f['id'] ?? 0);
    check('criar: 201', $c === 201, [$c, $f]);
    check('criar: preço pago = preço normal', num($f, 'paid_price') === 20.0, $f);
    check('criar: sem portes e 1 rolo', num($f, 'shipping_cost') === 0.0 && ($f['spools_in_order'] ?? null) === 1, $f);

    // criar sem preço pago: já não é obrigatório
    [$c, $g] = call('POST', '/filaments', [
        'material' => 'PETG', 'color_name' => 'Teste sem pago', 'list_price' => 15.5,
    ], $token);
    check('criar sem preço pago: 201 e pago = 15,5', $c === 201 && num($g, 'paid_price') === 15.5, [$c, $g]);

    // editar: os três campos são ignorados, o resto muda
    [$c, $e] = call('PUT', "/filaments/$id", [
        'empty_spool_g' => 210, 'list_price' => 22.0,
        'paid_price' => 1.0, 'shipping_cost' => 9.0, 'spools_in_order' => 5,
    ], $token);
    check('editar: 200', $c === 200, [$c, $e]);
    check('editar: tara e preço normal mudam', ($e['empty_spool_g'] ?? null) === 210 && num($e, 'list_price') === 22.0, $e);
    check('editar: preço pago, portes e rolos ficam', num($e, 'paid_price') === 20.0
        && num($e, 'shipping_cost') === 0.0 && ($e['spools_in_order'] ?? null) === 1, $e);
} catch (Throwable $ex) {
    $failures++;
    echo 'FAIL  exceção: ' . get_class($ex) . ': ' . $ex->getMessage() . "\n";
} finally {
    // só os filamentos que o teste criou
    $pdo->prepare('DELETE FROM filaments WHERE id > ?')->execute([$maxFilament]);
}

echo $failures === 0 ? "\nTudo bem.\n" : "\n$failures falha(s).\n";
exit($failures);
