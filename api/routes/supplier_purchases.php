<?php
declare(strict_types=1);

use Psr\Http\Message\ResponseInterface as Response;
use Psr\Http\Message\ServerRequestInterface as Request;

// ═══════════════ Compras a fornecedores e resumo do investimento ═══════════════
// Só o administrador vê e muda (há preços). As contas e a validação estão em
// src/supplier_purchases.php e src/investment.php; aqui só há pedidos e respostas.

/**
 * Corre uma escrita das compras e traduz as exceções em respostas:
 * dados inválidos → 422; compra inexistente → 404; livro de stock incoerente → 409.
 */
function supplierPurchaseGuard(Response $response, callable $action): Response
{
    try {
        return $action();
    } catch (InvalidArgumentException $e) {
        return fail($response, $e->getMessage(), 422);
    } catch (RuntimeException $e) {
        if (str_contains($e->getMessage(), 'movimento de stock')) {
            return fail($response, $e->getMessage(), 409);
        }
        return fail($response, $e->getMessage(), 404);
    }
}

// GET /api/supplier-purchases → todas as compras, com as linhas
$app->get('/api/supplier-purchases', function (Request $request, Response $response) {
    return json($response, supplierPurchases());
})->add($requireAdmin)->add($requireAuth);

// POST /api/supplier-purchases → registar uma compra
$app->post('/api/supplier-purchases', function (Request $request, Response $response) {
    return supplierPurchaseGuard($response, function () use ($request, $response) {
        $id = createSupplierPurchase(body($request), $request->getAttribute('userId'));
        $purchase = supplierPurchase($id);
        if ($purchase === null) {
            return fail($response, 'A compra foi gravada mas não foi possível lê-la. Atualize a página e confirme a lista.', 500);
        }
        return json($response, $purchase, 201);
    });
})->add($requireAdmin)->add($requireAuth);

// PUT /api/supplier-purchases/{id} → corrigir uma compra (o stock acompanha)
$app->put('/api/supplier-purchases/{id}', function (Request $request, Response $response, array $args) {
    return supplierPurchaseGuard($response, function () use ($request, $response, $args) {
        $id = (int) $args['id'];
        updateSupplierPurchase($id, body($request), $request->getAttribute('userId'));
        $purchase = supplierPurchase($id);
        if ($purchase === null) {
            return fail($response, 'Essa compra não existe.', 404);
        }
        return json($response, $purchase);
    });
})->add($requireAdmin)->add($requireAuth);

// DELETE /api/supplier-purchases/{id} → apagar (desfaz o efeito no stock)
$app->delete('/api/supplier-purchases/{id}', function (Request $request, Response $response, array $args) {
    return supplierPurchaseGuard($response, function () use ($request, $response, $args) {
        deleteSupplierPurchase((int) $args['id'], $request->getAttribute('userId'));
        return $response->withStatus(204);
    });
})->add($requireAdmin)->add($requireAuth);

// GET /api/investment-summary → investido, retorno e desperdício
$app->get('/api/investment-summary', function (Request $request, Response $response) {
    return json($response, investmentSummary(date('Y-m-d')));
})->add($requireAdmin)->add($requireAuth);
