<?php
declare(strict_types=1);

// Compras a fornecedores (migração 016). Uma compra tem fornecedor, data, portes e linhas:
//   - filament: rolos; cada linha gera um movimento 'purchase' no livro do stock (src/stock.php);
//   - component: embalagens/componentes; soma a components.stock_qty;
//   - other: equipamento, ferramentas... só conta no total.
// Os portes repartem-se pelas linhas na proporção do valor (shipping_share). Quem corrige uma compra
// nunca edita movimentos: anula o antigo (reversal) e grava um novo, como em todo o livro do stock.
// Aqui vivem as contas e as gravações; as rotas só as chamam.

/** A compra pedida não existe (a rota responde 404). */
class PurchaseNotFoundException extends RuntimeException
{
}

/** O livro de stock não bate certo com a compra (a rota responde 409; nada foi alterado). */
class PurchaseLedgerException extends RuntimeException
{
}

/**
 * Corre uma escrita das compras e traduz as exceções em respostas:
 * dados inválidos → 422; compra inexistente → 404; livro de stock incoerente → 409;
 * erro da base de dados → 500 com mensagem simples (o detalhe vai para o log, nunca para a app).
 */
function supplierPurchaseGuard(\Psr\Http\Message\ResponseInterface $response, callable $action): \Psr\Http\Message\ResponseInterface
{
    try {
        return $action();
    } catch (InvalidArgumentException $e) {
        return fail($response, $e->getMessage(), 422);
    } catch (PurchaseNotFoundException $e) {
        return fail($response, $e->getMessage(), 404);
    } catch (PurchaseLedgerException $e) {
        return fail($response, $e->getMessage(), 409);
    } catch (PDOException $e) {
        error_log('supplier_purchases: ' . $e->getMessage());
        return fail($response, 'Não foi possível gravar a compra. Tenta outra vez.', 500);
    }
}

/**
 * Reparte os portes pelas linhas, na proporção do valor de cada uma (2 casas; a última leva o resto,
 * para a soma dar exatamente os portes). Se o valor total for 0, tudo 0 e a última leva os portes.
 *
 * @param float[]|int[] $lineValues valor de cada linha (quantidade × preço)
 * @return float[]
 */
function splitShipping(float $shipping, array $lineValues): array
{
    $n = count($lineValues);
    if ($n === 0) {
        return [];
    }
    $total = 0.0;
    foreach ($lineValues as $v) {
        $total += (float) $v;
    }

    $shares = [];
    $given = 0.0;
    for ($i = 0; $i < $n - 1; $i++) {
        $share = $total > 0 ? round($shipping * (float) $lineValues[$i] / $total, 2) : 0.0;
        $shares[] = $share;
        $given += $share;
    }
    $shares[] = round($shipping - $given, 2);
    return $shares;
}

/** Um inteiro vindo do JSON (aceita "3" em texto); null se não for um inteiro. */
function purchaseInt(mixed $value): ?int
{
    if (is_int($value)) {
        return $value;
    }
    if (is_string($value) && preg_match('/^\s*-?\d+\s*$/', $value) === 1) {
        return (int) trim($value);
    }
    if (is_float($value) && floor($value) === $value && abs($value) < 1e9) {
        return (int) $value;
    }
    return null;
}

/** Um número vindo do JSON (aceita "12.5" em texto); null se não for um número. */
function purchaseNumber(mixed $value): ?float
{
    if (is_int($value) || is_float($value)) {
        return (float) $value;
    }
    if (is_string($value) && is_numeric(trim($value))) {
        return (float) trim($value);
    }
    return null;
}

/**
 * Valida e limpa os dados de uma compra. Lança InvalidArgumentException (mensagem em português).
 * Devolve o mesmo formato, já com os tipos certos e o texto aparado.
 */
function cleanSupplierPurchase(array $data, PDO $pdo): array
{
    $supplier = trim((string) ($data['supplier'] ?? ''));
    $len = mb_strlen($supplier);
    if ($len < 1 || $len > 80) {
        throw new InvalidArgumentException('O fornecedor tem de ter entre 1 e 80 caracteres.');
    }

    $date = (string) ($data['purchase_date'] ?? '');
    if (preg_match('/^(\d{4})-(\d{2})-(\d{2})$/', $date, $m) !== 1 || !checkdate((int) $m[2], (int) $m[3], (int) $m[1])) {
        throw new InvalidArgumentException('A data da compra não é válida.');
    }
    // "Hoje" vem da base de dados, a mesma que escreve o NOW() dos movimentos.
    $today = (string) $pdo->query('SELECT CURDATE()')->fetchColumn();
    if ($date > $today) {
        throw new InvalidArgumentException('A data da compra não pode ser no futuro.');
    }

    $shipping = purchaseNumber($data['shipping_cost'] ?? 0);
    if ($shipping === null) {
        throw new InvalidArgumentException('Os portes têm de ser um número.');
    }
    if ($shipping < 0) {
        throw new InvalidArgumentException('Os portes não podem ser negativos.');
    }
    if ($shipping > 99999999.99) {
        throw new InvalidArgumentException('Os portes são demasiado grandes.');
    }

    $note = $data['note'] ?? null;
    if ($note !== null && !is_string($note)) {
        throw new InvalidArgumentException('A nota tem de ser texto.');
    }
    $note = $note === null ? null : trim($note);
    if ($note === '') {
        $note = null;
    }
    if ($note !== null && mb_strlen($note) > 255) {
        throw new InvalidArgumentException('A nota não pode ter mais de 255 caracteres.');
    }

    $lines = $data['lines'] ?? null;
    if (!is_array($lines) || count($lines) < 1) {
        throw new InvalidArgumentException('A compra precisa de pelo menos uma linha.');
    }
    if (count($lines) > 50) {
        throw new InvalidArgumentException('Uma compra não pode ter mais de 50 linhas.');
    }

    $clean = [];
    foreach (array_values($lines) as $line) {
        if (!is_array($line)) {
            throw new InvalidArgumentException('Cada linha da compra tem de ter os seus campos.');
        }
        $kind = $line['kind'] ?? null;
        if (!in_array($kind, ['filament', 'component', 'other'], true)) {
            throw new InvalidArgumentException('O tipo da linha tem de ser filamento, componente ou outro.');
        }

        $qty = purchaseInt($line['quantity'] ?? null);
        if ($qty === null) {
            throw new InvalidArgumentException('A quantidade tem de ser um número inteiro.');
        }
        if ($kind === 'filament') {
            // 255 é o máximo de filaments.spools_in_order (TINYINT UNSIGNED).
            if ($qty < 1 || $qty > 255) {
                throw new InvalidArgumentException('O número de rolos tem de estar entre 1 e 255.');
            }
        } elseif ($qty < 1 || $qty > 65535) {
            throw new InvalidArgumentException('A quantidade tem de estar entre 1 e 65535.');
        }

        $price = purchaseNumber($line['unit_price'] ?? null);
        if ($price === null || $price <= 0) {
            throw new InvalidArgumentException('O preço tem de ser maior que zero.');
        }
        if ($price > 99999999.99) {
            throw new InvalidArgumentException('O preço é demasiado grande.');
        }

        $description = $line['description'] ?? null;
        $description = is_string($description) ? trim($description) : null;
        if ($description === '') {
            $description = null;
        }
        if ($description !== null && mb_strlen($description) > 120) {
            throw new InvalidArgumentException('A descrição não pode ter mais de 120 caracteres.');
        }

        $filamentId = null;
        $componentId = null;
        if ($kind === 'filament') {
            $filamentId = purchaseInt($line['filament_id'] ?? null);
            $st = $pdo->prepare('SELECT 1 FROM filaments WHERE id = ?');
            $st->execute([$filamentId]);
            if ($filamentId === null || $st->fetchColumn() === false) {
                throw new InvalidArgumentException('Esse filamento não existe.');
            }
        } elseif ($kind === 'component') {
            $componentId = purchaseInt($line['component_id'] ?? null);
            $st = $pdo->prepare('SELECT 1 FROM components WHERE id = ?');
            $st->execute([$componentId]);
            if ($componentId === null || $st->fetchColumn() === false) {
                throw new InvalidArgumentException('Esse componente não existe.');
            }
        } elseif ($description === null) {
            throw new InvalidArgumentException('A linha "outro" precisa de uma descrição.');
        }

        $lineId = $line['id'] ?? null;
        $lineId = $lineId === null ? null : purchaseInt($lineId);

        $clean[] = [
            'id' => $lineId,
            'kind' => $kind,
            'filament_id' => $filamentId,
            'component_id' => $componentId,
            'description' => $description,
            'quantity' => $qty,
            'unit_price' => round($price, 2),
        ];
    }

    // Desconto do vendedor na compra toda (migração 017): só baixa o total, nunca abaixo de 0.
    $discount = purchaseNumber($data['discount'] ?? 0);
    if ($discount === null) {
        throw new InvalidArgumentException('O desconto tem de ser um número.');
    }
    if ($discount < 0) {
        throw new InvalidArgumentException('O desconto não pode ser negativo.');
    }
    $gross = round($shipping, 2);
    foreach ($clean as $l) {
        $gross += $l['quantity'] * $l['unit_price'];
    }
    if (round($discount, 2) > round($gross, 2)) {
        throw new InvalidArgumentException('O desconto não pode ser maior que o total da compra.');
    }

    return [
        'supplier' => $supplier,
        'purchase_date' => $date,
        'shipping_cost' => round($shipping, 2),
        'discount' => round($discount, 2),
        'note' => $note,
        'lines' => $clean,
    ];
}

/** O momento do movimento de uma compra: agora, se a data é hoje; senão, as 12:00 desse dia. */
function purchaseMovementTime(string $purchaseDate, string $today): ?string
{
    return $purchaseDate === $today ? null : $purchaseDate . ' 12:00:00';
}

/**
 * Aplica o efeito de uma linha no stock: filamento → movimento 'purchase'; componente → stock_qty.
 * Devolve [grams, units_added] (o que ficou "fotografado" na linha).
 */
function applyPurchaseLine(PDO $pdo, int $lineId, array $line, float $share, string $purchaseDate, ?int $userId): array
{
    $today = (string) $pdo->query('SELECT CURDATE()')->fetchColumn();

    if ($line['kind'] === 'filament') {
        $st = $pdo->prepare('SELECT spool_weight_g FROM filaments WHERE id = ? FOR UPDATE');
        $st->execute([$line['filament_id']]);
        $grams = round($line['quantity'] * (int) $st->fetchColumn(), 2);
        $at = purchaseMovementTime($purchaseDate, $today);
        $pdo->prepare(
            "INSERT INTO filament_movements
               (filament_id, movement_type, grams, spools, paid_price, shipping_cost,
                supplier_purchase_line_id, user_id, created_at)
             VALUES (?, 'purchase', ?, ?, ?, ?, ?, ?, COALESCE(?, NOW()))"
        )->execute([
            $line['filament_id'], $grams, $line['quantity'], $line['unit_price'], round($share, 2),
            $lineId, $userId, $at,
        ]);
        return [$grams, null];
    }

    if ($line['kind'] === 'component') {
        $st = $pdo->prepare('SELECT units_per_pack FROM components WHERE id = ? FOR UPDATE');
        $st->execute([$line['component_id']]);
        $units = $line['quantity'] * (int) $st->fetchColumn();
        $pdo->prepare('UPDATE components SET stock_qty = stock_qty + ? WHERE id = ?')
            ->execute([$units, $line['component_id']]);
        return [null, $units];
    }

    return [null, null];
}

/**
 * Desfaz o efeito de uma linha já gravada ($row = a linha da base de dados): filamento → anula o
 * movimento 'purchase' vivo (o que não tem 'reversal' a apontá-lo) com um 'reversal' de agora;
 * componente → tira o units_added do stock_qty.
 */
function retirePurchaseLine(PDO $pdo, array $row, ?int $userId): void
{
    if ($row['kind'] === 'filament') {
        $st = $pdo->prepare(
            "SELECT m.id, m.filament_id, m.grams
               FROM filament_movements m
              WHERE m.supplier_purchase_line_id = ? AND m.movement_type = 'purchase'
                AND NOT EXISTS (SELECT 1 FROM filament_movements r WHERE r.reverses_id = m.id)
              FOR UPDATE"
        );
        $st->execute([$row['id']]);
        $live = $st->fetchAll();
        if (count($live) !== 1) {
            // Erro mudo é o pior: se o livro e a linha não batem certo, pára tudo.
            throw new PurchaseLedgerException('O movimento de stock desta linha não foi encontrado; nada foi alterado.');
        }
        $m = $live[0];
        $pdo->prepare(
            "INSERT INTO filament_movements (filament_id, movement_type, grams, reverses_id, note, user_id)
             VALUES (?, 'reversal', ?, ?, 'Compra a fornecedor corrigida ou apagada', ?)"
        )->execute([$m['filament_id'], -round((float) $m['grams'], 2), $m['id'], $userId]);
    } elseif ($row['kind'] === 'component' && $row['units_added'] !== null) {
        $pdo->prepare('SELECT 1 FROM components WHERE id = ? FOR UPDATE')->execute([$row['component_id']]);
        $pdo->prepare('UPDATE components SET stock_qty = stock_qty - ? WHERE id = ?')
            ->execute([(int) $row['units_added'], $row['component_id']]);
    }
}

/**
 * Passa o preço da compra mais recente (purchase_date DESC, linha DESC) para a ficha do filamento ou
 * do componente. Sem linhas que sobrem, não mexe na ficha.
 */
function refreshFilamentPrice(PDO $pdo, int $filamentId): void
{
    $st = $pdo->prepare(
        "SELECT l.unit_price, l.shipping_share, l.quantity
           FROM supplier_purchase_lines l
           JOIN supplier_purchases p ON p.id = l.purchase_id
          WHERE l.kind = 'filament' AND l.filament_id = ?
          ORDER BY p.purchase_date DESC, l.id DESC
          LIMIT 1"
    );
    $st->execute([$filamentId]);
    $last = $st->fetch();
    if ($last === false) {
        return;
    }
    $pdo->prepare('UPDATE filaments SET paid_price = ?, shipping_cost = ?, spools_in_order = ? WHERE id = ?')
        ->execute([$last['unit_price'], $last['shipping_share'], $last['quantity'], $filamentId]);
}

function refreshComponentPrice(PDO $pdo, int $componentId): void
{
    $st = $pdo->prepare(
        "SELECT l.unit_price
           FROM supplier_purchase_lines l
           JOIN supplier_purchases p ON p.id = l.purchase_id
          WHERE l.kind = 'component' AND l.component_id = ?
          ORDER BY p.purchase_date DESC, l.id DESC
          LIMIT 1"
    );
    $st->execute([$componentId]);
    $price = $st->fetchColumn();
    if ($price === false) {
        return;
    }
    $pdo->prepare('UPDATE components SET pack_price = ? WHERE id = ?')->execute([$price, $componentId]);
}

/** Atualiza as fichas de tudo o que a escrita tocou ($touched = ['filament' => [ids], 'component' => [ids]]). */
function refreshTouchedPrices(PDO $pdo, array $touched): void
{
    foreach (array_unique($touched['filament']) as $id) {
        refreshFilamentPrice($pdo, (int) $id);
    }
    foreach (array_unique($touched['component']) as $id) {
        refreshComponentPrice($pdo, (int) $id);
    }
}

/** Regista o filamento/componente de uma linha como tocado. */
function markTouched(array &$touched, array $line): void
{
    if (($line['filament_id'] ?? null) !== null) {
        $touched['filament'][] = (int) $line['filament_id'];
    }
    if (($line['component_id'] ?? null) !== null) {
        $touched['component'][] = (int) $line['component_id'];
    }
}

/** Cria uma compra com as suas linhas e o efeito no stock. Devolve o id da compra. */
function createSupplierPurchase(array $data, ?int $userId): int
{
    return stockInTransaction(function (PDO $pdo) use ($data, $userId): int {
        $d = cleanSupplierPurchase($data, $pdo);

        $pdo->prepare(
            'INSERT INTO supplier_purchases (supplier, purchase_date, shipping_cost, discount, note, user_id) VALUES (?, ?, ?, ?, ?, ?)'
        )->execute([$d['supplier'], $d['purchase_date'], $d['shipping_cost'], $d['discount'], $d['note'], $userId]);
        $purchaseId = (int) $pdo->lastInsertId();

        $values = array_map(fn($l) => $l['quantity'] * $l['unit_price'], $d['lines']);
        $shares = splitShipping($d['shipping_cost'], $values);

        $touched = ['filament' => [], 'component' => []];
        foreach ($d['lines'] as $i => $line) {
            $pdo->prepare(
                'INSERT INTO supplier_purchase_lines
                   (purchase_id, kind, filament_id, component_id, description, quantity, unit_price, shipping_share)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
            )->execute([
                $purchaseId, $line['kind'], $line['filament_id'], $line['component_id'], $line['description'],
                $line['quantity'], $line['unit_price'], $shares[$i],
            ]);
            $lineId = (int) $pdo->lastInsertId();

            [$grams, $units] = applyPurchaseLine($pdo, $lineId, $line, $shares[$i], $d['purchase_date'], $userId);
            $pdo->prepare('UPDATE supplier_purchase_lines SET grams = ?, units_added = ? WHERE id = ?')
                ->execute([$grams, $units, $lineId]);
            markTouched($touched, $line);
        }

        refreshTouchedPrices($pdo, $touched);
        return $purchaseId;
    });
}

/**
 * Edita uma compra. As partes dos portes recalculam-se; só as linhas que mudaram mexem no stock
 * (anulam o movimento antigo e gravam um novo); as linhas que deixam de existir anulam-se.
 */
function updateSupplierPurchase(int $id, array $data, ?int $userId): void
{
    stockInTransaction(function (PDO $pdo) use ($id, $data, $userId): void {
        $st = $pdo->prepare('SELECT purchase_date, discount FROM supplier_purchases WHERE id = ? FOR UPDATE');
        $st->execute([$id]);
        $old = $st->fetch();
        if ($old === false) {
            throw new PurchaseNotFoundException('Essa compra não existe.');
        }
        $oldDate = $old['purchase_date'];

        // As apps de Windows e Android v0.3.2 não conhecem o desconto e não mandam o campo:
        // sem ele, fica o desconto gravado (antes passava a 0 sem ninguém saber).
        if (!array_key_exists('discount', $data)) {
            $data['discount'] = (float) $old['discount'];
        }

        $d = cleanSupplierPurchase($data, $pdo);

        $st = $pdo->prepare('SELECT * FROM supplier_purchase_lines WHERE purchase_id = ? ORDER BY id FOR UPDATE');
        $st->execute([$id]);
        $existing = [];
        foreach ($st->fetchAll() as $row) {
            $existing[(int) $row['id']] = $row;
        }

        $seen = [];
        foreach ($d['lines'] as $line) {
            if ($line['id'] === null) {
                continue;
            }
            if (!isset($existing[$line['id']]) || isset($seen[$line['id']])) {
                throw new InvalidArgumentException('Uma das linhas não pertence a esta compra.');
            }
            $seen[$line['id']] = true;
        }

        $values = array_map(fn($l) => $l['quantity'] * $l['unit_price'], $d['lines']);
        $shares = splitShipping($d['shipping_cost'], $values);

        $touched = ['filament' => [], 'component' => []];

        // Linhas que saem.
        foreach ($existing as $lineId => $row) {
            if (isset($seen[$lineId])) {
                continue;
            }
            retirePurchaseLine($pdo, $row, $userId);
            markTouched($touched, $row);
            $pdo->prepare('DELETE FROM supplier_purchase_lines WHERE id = ?')->execute([$lineId]);
        }

        $pdo->prepare('UPDATE supplier_purchases SET supplier = ?, purchase_date = ?, shipping_cost = ?, discount = ?, note = ? WHERE id = ?')
            ->execute([$d['supplier'], $d['purchase_date'], $d['shipping_cost'], $d['discount'], $d['note'], $id]);

        foreach ($d['lines'] as $i => $line) {
            $share = $shares[$i];
            if ($line['id'] === null) {
                $pdo->prepare(
                    'INSERT INTO supplier_purchase_lines
                       (purchase_id, kind, filament_id, component_id, description, quantity, unit_price, shipping_share)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
                )->execute([
                    $id, $line['kind'], $line['filament_id'], $line['component_id'], $line['description'],
                    $line['quantity'], $line['unit_price'], $share,
                ]);
                $lineId = (int) $pdo->lastInsertId();
                [$grams, $units] = applyPurchaseLine($pdo, $lineId, $line, $share, $d['purchase_date'], $userId);
                $pdo->prepare('UPDATE supplier_purchase_lines SET grams = ?, units_added = ? WHERE id = ?')
                    ->execute([$grams, $units, $lineId]);
                markTouched($touched, $line);
                continue;
            }

            $row = $existing[$line['id']];
            // Mudar a data da compra conta como mudança nas linhas de filamento: o movimento leva a data da compra
            // e os movimentos nunca se editam (anula-se e grava-se de novo). Componentes e "outro" não são afetados.
            $dateMoves = $line['kind'] === 'filament' && $oldDate !== $d['purchase_date'];
            $same = !$dateMoves
                && $row['kind'] === $line['kind']
                && ($row['filament_id'] === null ? null : (int) $row['filament_id']) === $line['filament_id']
                && ($row['component_id'] === null ? null : (int) $row['component_id']) === $line['component_id']
                && (int) $row['quantity'] === $line['quantity']
                && round((float) $row['unit_price'], 2) === $line['unit_price']
                && round((float) $row['shipping_share'], 2) === round($share, 2);

            if ($same) {
                // Nada que mexa no stock: só a descrição pode ter mudado.
                $pdo->prepare('UPDATE supplier_purchase_lines SET description = ? WHERE id = ?')
                    ->execute([$line['description'], $line['id']]);
                markTouched($touched, $line);
                continue;
            }

            retirePurchaseLine($pdo, $row, $userId);
            markTouched($touched, $row);
            $pdo->prepare(
                'UPDATE supplier_purchase_lines
                    SET kind = ?, filament_id = ?, component_id = ?, description = ?, quantity = ?,
                        unit_price = ?, shipping_share = ?, grams = NULL, units_added = NULL
                  WHERE id = ?'
            )->execute([
                $line['kind'], $line['filament_id'], $line['component_id'], $line['description'],
                $line['quantity'], $line['unit_price'], $share, $line['id'],
            ]);
            [$grams, $units] = applyPurchaseLine($pdo, $line['id'], $line, $share, $d['purchase_date'], $userId);
            $pdo->prepare('UPDATE supplier_purchase_lines SET grams = ?, units_added = ? WHERE id = ?')
                ->execute([$grams, $units, $line['id']]);
            markTouched($touched, $line);
        }

        refreshTouchedPrices($pdo, $touched);
    });
}

/** Apaga uma compra: retira todas as linhas (anula o stock) e depois apaga-a. O stock pode ficar negativo. */
function deleteSupplierPurchase(int $id, ?int $userId): void
{
    stockInTransaction(function (PDO $pdo) use ($id, $userId): void {
        $st = $pdo->prepare('SELECT id FROM supplier_purchases WHERE id = ? FOR UPDATE');
        $st->execute([$id]);
        if ($st->fetchColumn() === false) {
            throw new PurchaseNotFoundException('Essa compra não existe.');
        }

        $st = $pdo->prepare('SELECT * FROM supplier_purchase_lines WHERE purchase_id = ? ORDER BY id FOR UPDATE');
        $st->execute([$id]);
        $touched = ['filament' => [], 'component' => []];
        foreach ($st->fetchAll() as $row) {
            retirePurchaseLine($pdo, $row, $userId);
            markTouched($touched, $row);
        }

        // As linhas saem em cascata; os movimentos ficam, sem a ligação (ON DELETE SET NULL).
        $pdo->prepare('DELETE FROM supplier_purchases WHERE id = ?')->execute([$id]);
        refreshTouchedPrices($pdo, $touched);
    });
}

/** Uma linha da base de dados com os tipos certos. */
function supplierPurchaseLineOut(array $r): array
{
    return [
        'id' => (int) $r['id'],
        'kind' => $r['kind'],
        'filament_id' => $r['filament_id'] === null ? null : (int) $r['filament_id'],
        'component_id' => $r['component_id'] === null ? null : (int) $r['component_id'],
        'description' => $r['description'],
        'quantity' => (int) $r['quantity'],
        'unit_price' => (float) $r['unit_price'],
        'shipping_share' => (float) $r['shipping_share'],
        'grams' => $r['grams'] === null ? null : (float) $r['grams'],
        'units_added' => $r['units_added'] === null ? null : (int) $r['units_added'],
    ];
}

/** Uma compra da base de dados, com as linhas e o total (Σ quantidade × preço + portes − desconto). */
function supplierPurchaseOut(array $r, array $lines): array
{
    $total = (float) $r['shipping_cost'] - (float) $r['discount'];
    foreach ($lines as $l) {
        $total += $l['quantity'] * $l['unit_price'];
    }
    return [
        'id' => (int) $r['id'],
        'supplier' => $r['supplier'],
        'purchase_date' => $r['purchase_date'],
        'shipping_cost' => (float) $r['shipping_cost'],
        'discount' => (float) $r['discount'],
        'note' => $r['note'],
        'user_id' => $r['user_id'] === null ? null : (int) $r['user_id'],
        'created_at' => $r['created_at'],
        'lines' => $lines,
        'total' => round($total, 2),
    ];
}

/** Todas as compras, as mais recentes primeiro, cada uma com as suas linhas e o total. */
function supplierPurchases(): array
{
    $pdo = db();
    $byPurchase = [];
    foreach ($pdo->query('SELECT * FROM supplier_purchase_lines ORDER BY id')->fetchAll() as $l) {
        $byPurchase[(int) $l['purchase_id']][] = supplierPurchaseLineOut($l);
    }
    $out = [];
    foreach ($pdo->query('SELECT * FROM supplier_purchases ORDER BY purchase_date DESC, id DESC')->fetchAll() as $r) {
        $out[] = supplierPurchaseOut($r, $byPurchase[(int) $r['id']] ?? []);
    }
    return $out;
}

/** Uma compra com as linhas e o total; null se não existir. */
function supplierPurchase(int $id): ?array
{
    $pdo = db();
    $st = $pdo->prepare('SELECT * FROM supplier_purchases WHERE id = ?');
    $st->execute([$id]);
    $r = $st->fetch();
    if ($r === false) {
        return null;
    }
    $st = $pdo->prepare('SELECT * FROM supplier_purchase_lines WHERE purchase_id = ? ORDER BY id');
    $st->execute([$id]);
    $lines = array_map('supplierPurchaseLineOut', $st->fetchAll());
    return supplierPurchaseOut($r, $lines);
}
