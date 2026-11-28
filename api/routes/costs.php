<?php
declare(strict_types=1);

use Psr\Http\Message\ResponseInterface as Response;
use Psr\Http\Message\ServerRequestInterface as Request;

// ═══════════════ Custos e preços ═══════════════
// Tudo o que custa produzir e enviar. Só o administrador vê e muda,
// exceto os canais, que o colaborador vê sem as taxas, e os filamentos, que vê sem os preços
// (precisa deles para criar encomendas: são as cores).

// ─────────── Filamentos ───────────
tableRoutes($app, '/api/filaments', 'filaments', [
    'id' => 'int',
    'material' => 'string',
    'brand' => 'string',
    'color_name' => 'string',
    'color_hex' => 'string',
    'spool_weight_g' => 'int',
    'empty_spool_g' => 'int', // a tara: peso do carretel vazio (0 = por saber); o colaborador também a vê
    'list_price' => 'float',
    'paid_price' => 'float',
    'shipping_cost' => 'float',
    'spools_in_order' => 'int',
    'min_stock_g' => 'int',
    'is_active' => 'bool',
], required: ['material', 'color_name', 'list_price'], canCreate: true,
   orderBy: 'material, color_name', requireAuth: $requireAuth, requireAdmin: $requireAdmin,
   hiddenFromStaff: ['list_price', 'paid_price', 'shipping_cost', 'spools_in_order'],
   // O preço pago, os portes e os rolos da encomenda vêm só das compras a fornecedores
   // (src/supplier_purchases.php: vale a compra mais recente). Editar a ficha não lhes mexe.
   ignoredOnUpdate: ['paid_price', 'shipping_cost', 'spools_in_order'],
   // Um filamento novo, ainda sem compras, conta pelo preço normal até à primeira compra.
   prepareCreate: function (array $body): array {
       $body['paid_price'] = $body['list_price'] ?? null;
       $body['shipping_cost'] = 0;
       $body['spools_in_order'] = 1;
       return $body;
   });

// ─────────── Embalagens e componentes ───────────
tableRoutes($app, '/api/components', 'components', [
    'id' => 'int',
    'name' => 'string',
    'kind' => 'string',
    'size_label' => 'string',
    'weight_g' => 'int',
    'pack_price' => 'float',
    'units_per_pack' => 'int',
    'stock_qty' => 'int',
    'min_stock_qty' => 'int',
], required: ['name', 'kind', 'pack_price'], canCreate: true,
   orderBy: 'kind, name', requireAuth: $requireAuth, requireAdmin: $requireAdmin);

// ─────────── Impressoras (só mudar) ───────────
tableRoutes($app, '/api/printers', 'printers', [
    'id' => 'int',
    'name' => 'string',
    'power_w' => 'int',
    'purchase_price' => 'float',
    'lifespan_hours' => 'int',
    'yearly_maintenance' => 'float',
    'yearly_hours' => 'int',
    'is_default' => 'bool',
], required: [], canCreate: false,
   orderBy: 'is_default DESC, name', requireAuth: $requireAuth, requireAdmin: $requireAdmin);

// ─────────── Escalões de portes (só mudar) ───────────
tableRoutes($app, '/api/shipping-rates', 'shipping_rates', [
    'id' => 'int',
    'carrier_id' => 'int',
    'zone_id' => 'int',
    'max_weight_g' => 'int',
    'price' => 'float',
], required: [], canCreate: false,
   orderBy: 'zone_id, max_weight_g', requireAuth: $requireAuth, requireAdmin: $requireAdmin);

// ─────────── Canais de venda ───────────
const CHANNEL_TYPES = [
    'id' => 'int',
    'code' => 'string',
    'name' => 'string',
    'transaction_fee' => 'float',
    'processing_fee' => 'float',
    'flat_fee' => 'float',
    'listing_fee' => 'float',
    'is_automatic' => 'bool',
];

// GET /api/channels → todos com sessão; o colaborador não recebe as taxas
$app->get('/api/channels', function (Request $request, Response $response) {
    $rows = db()->query('SELECT * FROM channels ORDER BY id')->fetchAll();
    $isAdmin = $request->getAttribute('role') === 'admin';
    $channels = array_map(function ($row) use ($isAdmin) {
        $channel = typed($row, CHANNEL_TYPES);
        if (!$isAdmin) {
            // esconder no servidor, e não só no ecrã: o colaborador nem recebe estes valores
            unset($channel['transaction_fee'], $channel['processing_fee'], $channel['flat_fee'], $channel['listing_fee']);
        }
        return $channel;
    }, $rows);
    return json($response, $channels);
})->add($requireAuth);

// PUT /api/channels/{id} → mudar as taxas (só o administrador; o código e o nome não mudam)
$app->put('/api/channels/{id}', function (Request $request, Response $response, array $args) {
    $id = (int) $args['id'];
    $body = body($request);
    $fees = ['transaction_fee', 'processing_fee', 'flat_fee', 'listing_fee'];
    foreach ($fees as $fee) {
        if (!isset($body[$fee]) || (float) $body[$fee] < 0) {
            return fail($response, 'As taxas têm de estar preenchidas e não podem ser negativas.', 422);
        }
    }
    if ((float) $body['transaction_fee'] + (float) $body['processing_fee'] >= 100) {
        return fail($response, 'As percentagens juntas têm de ficar abaixo de 100%.', 422);
    }
    $stmt = db()->prepare(
        'UPDATE channels SET transaction_fee = ?, processing_fee = ?, flat_fee = ?, listing_fee = ? WHERE id = ?'
    );
    $stmt->execute([...array_map(fn ($f) => (float) $body[$f], $fees), $id]);

    $row = db()->prepare('SELECT * FROM channels WHERE id = ?');
    $row->execute([$id]);
    $channel = $row->fetch();
    if (!$channel) {
        return fail($response, 'Este canal já não existe.', 404);
    }
    return json($response, typed($channel, CHANNEL_TYPES));
})->add($requireAdmin)->add($requireAuth);

// ─────────── Definições (tabela settings: chave → valor) ───────────
// Lidas por readSettings(), em src/costs.php (as contas também as usam).

// GET /api/settings → as definições de custos
$app->get('/api/settings', function (Request $request, Response $response) {
    return json($response, readSettings());
})->add($requireAdmin)->add($requireAuth);

// PUT /api/settings → gravar as definições
$app->put('/api/settings', function (Request $request, Response $response) {
    $body = body($request);
    if (isset($body['target_margin_pct'], $body['min_margin_pct'])
        && (float) $body['min_margin_pct'] >= (float) $body['target_margin_pct']) {
        return fail($response, 'A margem mínima tem de ser menor do que a margem alvo.', 422);
    }
    // grava cada valor que veio; se a chave não existir na tabela, cria-a
    $stmt = db()->prepare(
        'INSERT INTO settings (setting_key, setting_value) VALUES (?, ?)
         ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value)'
    );
    foreach (SETTINGS_MAP as $field => [$key, $type]) {
        if (array_key_exists($field, $body)) {
            $value = $type === 'bool' ? ($body[$field] ? '1' : '0') : (string) (float) $body[$field];
            $stmt->execute([$key, $value]);
        }
    }
    return json($response, readSettings());
})->add($requireAdmin)->add($requireAuth);

// ─────────── Custos fixos mensais (Etsy Plus, alojamento…) ───────────
// Cada custo vale de start_month até end_month (inclusive); sem fim = continua (migração 016).
// dates_confirmed = false enquanto o Rui não confirmou as datas.
const FIXED_COST_TYPES = [
    'id' => 'int',
    'name' => 'string',
    'monthly_value' => 'float',
    'start_month' => 'string',
    'end_month' => 'string',
    'dates_confirmed' => 'bool',
];

/** "AAAA-MM" ou "AAAA-MM-DD" → "AAAA-MM-01"; null se não for uma data de calendário. */
function fixedCostMonth(mixed $value): ?string
{
    if (!is_string($value) || preg_match('/^(\d{4})-(\d{2})(?:-(\d{2}))?$/', trim($value), $m) !== 1) {
        return null;
    }
    if (!checkdate((int) $m[2], isset($m[3]) ? (int) $m[3] : 1, (int) $m[1])) {
        return null;
    }
    return "$m[1]-$m[2]-01";
}

/** Valida um custo fixo completo; devolve [valores para gravar, erro]. */
function fixedCostClean(array $data): array
{
    $name = $data['name'] ?? null;
    if (!is_string($name) || trim($name) === '' || mb_strlen(trim($name)) > 80) {
        return [null, 'O nome tem de ter entre 1 e 80 caracteres.'];
    }
    $value = $data['monthly_value'] ?? null;
    if (!is_numeric($value) || (float) $value < 0 || (float) $value > 99999999) {
        return [null, 'O valor mensal tem de ser um número igual ou maior que zero.'];
    }
    $start = fixedCostMonth($data['start_month'] ?? null);
    if ($start === null) {
        return [null, 'O mês tem de ser no formato AAAA-MM.'];
    }
    $end = null;
    if (($data['end_month'] ?? null) !== null && $data['end_month'] !== '') {
        $end = fixedCostMonth($data['end_month']);
        if ($end === null) {
            return [null, 'O mês tem de ser no formato AAAA-MM.'];
        }
        if ($end < $start) {
            return [null, 'O mês de fim não pode ser antes do mês de início.'];
        }
    }
    return [[trim($name), round((float) $value, 2), $start, $end, !empty($data['dates_confirmed']) ? 1 : 0], null];
}

function fixedCostFind(int $id): ?array
{
    $st = db()->prepare('SELECT * FROM fixed_costs WHERE id = ?');
    $st->execute([$id]);
    return $st->fetch() ?: null;
}

// GET /api/fixed-costs → a lista (só administrador)
$app->get('/api/fixed-costs', function (Request $request, Response $response) {
    $rows = db()->query('SELECT * FROM fixed_costs ORDER BY name')->fetchAll();
    return json($response, array_map(fn ($r) => typed($r, FIXED_COST_TYPES), $rows));
})->add($requireAdmin)->add($requireAuth);

// POST /api/fixed-costs → criar (nome, valor e mês de início são obrigatórios)
$app->post('/api/fixed-costs', function (Request $request, Response $response) {
    $body = body($request);
    foreach (['name', 'monthly_value', 'start_month'] as $required) {
        if (!isset($body[$required]) || trim((string) $body[$required]) === '') {
            return fail($response, "Falta preencher: $required.", 422);
        }
    }
    [$values, $error] = fixedCostClean($body);
    if ($error !== null) {
        return fail($response, $error, 422);
    }
    db()->prepare(
        'INSERT INTO fixed_costs (name, monthly_value, start_month, end_month, dates_confirmed) VALUES (?, ?, ?, ?, ?)'
    )->execute($values);
    return json($response, typed(fixedCostFind((int) db()->lastInsertId()), FIXED_COST_TYPES), 201);
})->add($requireAdmin)->add($requireAuth);

// PUT /api/fixed-costs/{id} → mudar (só o que veio; as datas são conferidas no resultado final)
$app->put('/api/fixed-costs/{id}', function (Request $request, Response $response, array $args) {
    $id = (int) $args['id'];
    $current = fixedCostFind($id);
    if ($current === null) {
        return fail($response, 'Este registo já não existe.', 404);
    }
    $body = body($request);
    $keys = ['name', 'monthly_value', 'start_month', 'end_month', 'dates_confirmed'];
    $sent = array_intersect_key($body, array_flip($keys));
    if ($sent === []) {
        return fail($response, 'Não há nada para mudar.', 422);
    }
    [$values, $error] = fixedCostClean(array_merge($current, $sent));
    if ($error !== null) {
        return fail($response, $error, 422);
    }
    db()->prepare(
        'UPDATE fixed_costs SET name = ?, monthly_value = ?, start_month = ?, end_month = ?, dates_confirmed = ? WHERE id = ?'
    )->execute([...$values, $id]);
    return json($response, typed(fixedCostFind($id), FIXED_COST_TYPES));
})->add($requireAdmin)->add($requireAuth);

// DELETE /api/fixed-costs/{id} → apagar (não está ligado a nada: apaga-se sempre)
$app->delete('/api/fixed-costs/{id}', function (Request $request, Response $response, array $args) {
    db()->prepare('DELETE FROM fixed_costs WHERE id = ?')->execute([(int) $args['id']]);
    return $response->withStatus(204);
})->add($requireAdmin)->add($requireAuth);
