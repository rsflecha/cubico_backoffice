<?php
declare(strict_types=1);

use Dotenv\Dotenv;
use Slim\Factory\AppFactory;

require __DIR__ . '/../vendor/autoload.php';

// não dizer a quem pergunta que versão do PHP corre aqui (ajudava a escolher o ataque)
header_remove('X-Powered-By');

// as definições do ficheiro .env (palavra-passe da base de dados, segredo dos tokens…)
Dotenv::createImmutable(__DIR__ . '/..')->load();
$debug = ($_ENV['APP_DEBUG'] ?? 'false') === 'true';

require __DIR__ . '/../src/db.php';
require __DIR__ . '/../src/helpers.php';
require __DIR__ . '/../src/auth.php'; // os porteiros: $requireAuth e $requireAdmin
require __DIR__ . '/../src/tables.php'; // os pedidos habituais das tabelas simples
require __DIR__ . '/../src/costs.php';  // as contas oficiais (custo, portes)
require __DIR__ . '/../src/photos.php'; // as fotos dos produtos (gravar, conferir, endereço)
require __DIR__ . '/../src/sku.php';    // os SKU automáticos (CD3-SUP-01-01)
require __DIR__ . '/../src/production.php'; // encomenda paga → produção sozinha
require __DIR__ . '/../src/stock.php';  // o stock de filamento (livro de movimentos e as contas)
require __DIR__ . '/../src/supplier_purchases.php'; // as compras a fornecedores (linhas, portes, efeito no stock)
require __DIR__ . '/../src/investment.php'; // o resumo do investimento (investido, retorno, desperdício)
require __DIR__ . '/../src/etsy.php';   // a ligação à Etsy (OAuth e pedidos)
require __DIR__ . '/../src/etsy_sync.php'; // a importação das encomendas da Etsy
require __DIR__ . '/../src/etsy_listings.php'; // conferir os SKU dos anúncios
require __DIR__ . '/../src/passkeys.php'; // entrar com Face ID / impressão digital
require __DIR__ . '/../src/login_limit.php'; // limite de tentativas de login (contra robôs)
require __DIR__ . '/../src/push.php';   // avisos de encomendas novas no telemóvel
require __DIR__ . '/../src/cors.php';   // quem pode usar a API a partir de um browser

$app = AppFactory::create();
$app->addBodyParsingMiddleware();
$app->addRoutingMiddleware();
// mostrar os detalhes dos erros só em desenvolvimento, nunca no servidor a sério
$app->addErrorMiddleware($debug, true, true);
// o CORS por último: é o primeiro a correr, e junta os cabeçalhos a todas as respostas, até às de erro
$app->add($cors);

// as rotas, um ficheiro por módulo
require __DIR__ . '/../routes/health.php';
require __DIR__ . '/../routes/auth.php';
require __DIR__ . '/../routes/passkeys.php';
require __DIR__ . '/../routes/categories.php';
require __DIR__ . '/../routes/costs.php';
require __DIR__ . '/../routes/stock.php';
require __DIR__ . '/../routes/supplier_purchases.php';
require __DIR__ . '/../routes/products.php';
require __DIR__ . '/../routes/customers.php';
require __DIR__ . '/../routes/postal_codes.php';
require __DIR__ . '/../routes/orders.php';
require __DIR__ . '/../routes/production.php';
require __DIR__ . '/../routes/users.php';
require __DIR__ . '/../routes/etsy.php';
require __DIR__ . '/../routes/push.php';

$app->run();
