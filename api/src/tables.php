<?php
declare(strict_types=1);

use Psr\Http\Message\ResponseInterface as Response;
use Psr\Http\Message\ServerRequestInterface as Request;
use Slim\App;

/**
 * Cria os pedidos habituais de uma tabela simples:
 *   GET    {path}        → a lista         (só o administrador, ou todos com sessão se $everyoneCanList
 *                                            ou se houver $hiddenFromStaff: o colaborador recebe-a sem essas colunas)
 *   POST   {path}        → criar           (se $canCreate)
 *   PUT    {path}/{id}   → mudar uma linha
 * Criar e mudar são sempre só para o administrador.
 *
 * Muitas tabelas são iguais (filamentos, componentes, impressoras, portes…):
 * em vez de escrever os mesmos pedidos seis vezes, escrevem-se uma vez, aqui.
 *
 * Os nomes da tabela e das colunas vêm do NOSSO código, nunca da app,
 * por isso podem ir diretamente no SQL. Os VALORES vão sempre por "?".
 *
 * @param array $types    as colunas e os tipos: ['id' => 'int', 'name' => 'string', …]
 * @param array $required as colunas obrigatórias ao criar
 */
function tableRoutes(
    App $app,
    string $path,
    string $table,
    array $types,
    array $required,
    bool $canCreate,
    string $orderBy,
    callable $requireAuth,
    callable $requireAdmin,
    bool $everyoneCanList = false,
    array $hiddenFromStaff = [],
    array $ignoredOnUpdate = [],
    ?Closure $prepareCreate = null,
): void {
    // as colunas que a app pode mudar: todas menos o id e as datas automáticas
    $readOnly = ['id', 'created_at', 'updated_at'];
    $writable = array_values(array_filter(array_keys($types), fn ($c) => !in_array($c, $readOnly, true)));
    // ao mudar, estas colunas são ignoradas em silêncio (quem as escreve é outra parte da API;
    // apps antigas ainda as enviam e não podem estragar o valor certo)
    $updatable = array_values(array_diff($writable, $ignoredOnUpdate));

    $find = function (int $id) use ($table): ?array {
        $stmt = db()->prepare("SELECT * FROM $table WHERE id = ?");
        $stmt->execute([$id]);
        return $stmt->fetch() ?: null;
    };

    // GET → a lista
    $list = $app->get($path, function (Request $request, Response $response) use ($table, $types, $orderBy, $hiddenFromStaff) {
        $rows = db()->query("SELECT * FROM $table ORDER BY $orderBy")->fetchAll();
        $isAdmin = $request->getAttribute('role') === 'admin';
        return json($response, array_map(function ($row) use ($types, $isAdmin, $hiddenFromStaff) {
            $item = typed($row, $types);
            // esconder no servidor, e não só no ecrã: o colaborador nem recebe estes valores
            return $isAdmin ? $item : array_diff_key($item, array_flip($hiddenFromStaff));
        }, $rows));
    });
    if (!$everyoneCanList && $hiddenFromStaff === []) {
        $list->add($requireAdmin);
    }
    $list->add($requireAuth);

    // POST → criar
    if ($canCreate) {
        $app->post($path, function (Request $request, Response $response) use ($table, $types, $writable, $required, $find, $prepareCreate) {
            $body = body($request);
            // a tabela pode acertar o pedido antes de gravar (p.ex. valores que não vêm da app)
            if ($prepareCreate !== null) {
                $body = $prepareCreate($body);
            }
            foreach ($required as $column) {
                if (!isset($body[$column]) || trim((string) $body[$column]) === '') {
                    return fail($response, "Falta preencher: $column.", 422);
                }
            }
            // só as colunas que vieram no pedido (as outras ficam com o valor por omissão da tabela)
            $columns = array_values(array_filter($writable, fn ($c) => array_key_exists($c, $body)));
            $values = array_map(fn ($c) => dbValue($body[$c], $types[$c]), $columns);
            $marks = implode(', ', array_fill(0, count($columns), '?'));

            try {
                db()->prepare("INSERT INTO $table (" . implode(', ', $columns) . ") VALUES ($marks)")
                    ->execute($values);
            } catch (PDOException $e) {
                if (isDuplicate($e)) {
                    return fail($response, 'Já existe um registo igual.', 409);
                }
                throw $e;
            }
            return json($response, typed($find((int) db()->lastInsertId()), $types), 201);
        })->add($requireAdmin)->add($requireAuth);
    }

    // PUT {id} → mudar
    $app->put("$path/{id}", function (Request $request, Response $response, array $args) use ($table, $types, $updatable, $find) {
        $id = (int) $args['id'];
        if ($find($id) === null) {
            return fail($response, 'Este registo já não existe.', 404);
        }
        $body = body($request);
        $columns = array_values(array_filter($updatable, fn ($c) => array_key_exists($c, $body)));
        if ($columns === []) {
            return fail($response, 'Não há nada para mudar.', 422);
        }
        $sets = implode(', ', array_map(fn ($c) => "$c = ?", $columns));
        $values = array_map(fn ($c) => dbValue($body[$c], $types[$c]), $columns);
        $values[] = $id;

        try {
            db()->prepare("UPDATE $table SET $sets WHERE id = ?")->execute($values);
        } catch (PDOException $e) {
            if (isDuplicate($e)) {
                return fail($response, 'Já existe um registo igual.', 409);
            }
            throw $e;
        }
        return json($response, typed($find($id), $types));
    })->add($requireAdmin)->add($requireAuth);
}
