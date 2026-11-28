# Compras a fornecedores, investimento e retorno — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Registar compras a fornecedores (com linhas de filamento, componente e equipamento/outro) que enchem o Stock sozinhas, e mostrar no Dashboard quanto foi investido, quanto já voltou e quanto filamento se perdeu.

**Architecture:** Duas tabelas novas (`supplier_purchases`, `supplier_purchase_lines`) e uma coluna em `filament_movements` que diz de que linha veio cada compra. As escritas e as contas ficam em `api/src/supplier_purchases.php` e `api/src/investment.php`, testadas pela linha de comandos como o passo 2 (transação com rollback). A app ganha a feature `purchases` (Demo/Api por `demoModeProvider`), um separador em Custos e preços e um cartão no Dashboard. Os custos fixos passam a ter mês de início e de fim.

**Tech Stack:** PHP 8.3 + Slim 4 + MariaDB; Flutter 3.47, Riverpod 3, GoRouter 18, Freezed (`field_rename: snake`).

**Spec:** `docs/superpowers/specs/2026-11-28-compras-fornecedores-design.md` (aprovado pelo Rui a 2026-11-28). Correção ao desenho feita neste plano: as gramas vendidas são **só** Σ `variant_filaments.grams` (a Cor 2 já está lá dentro — `api/src/costs.php` tira as gramas da Cor 2 ao filamento principal); o desenho (5.8) dizia para somar também `grams_color_2`, o que contava a Cor 2 duas vezes. O desenho já foi corrigido no mesmo commit deste plano.

## Global Constraints

- PHP 8.3 (o servidor): nada só do 8.4. Todo o valor do utilizador entra por `?`. Escritas em várias tabelas numa transação (`stockInTransaction` de `api/src/stock.php`).
- Os movimentos de stock **nunca se editam nem se apagam**; uma correção é um `reversal` (`reverses_id` = o movimento anulado, `grams` = o simétrico).
- `filaments.paid_price` é **por rolo**; `filaments.shipping_cost` é a parte dos portes da compra e reparte-se por `spools_in_order` (`api/src/costs.php`, `filamentPricePerKg`).
- Rotas de compras e de resumo: só administrador, `->add($requireAdmin)->add($requireAuth)`; sem sessão 401, colaborador 403.
- Mensagens de erro da API em PT-PT, com `fail()`; respostas com `typed()` (DECIMAL → número).
- App: `import 'package:material_ui/material_ui.dart';`, imports `package:cubico_backoffice/...`, aspas duplas, dinheiro com `euro()`/`euroPer()`, campos com `decimalField()`/`parseDecimal()`, `mounted` depois de cada `await`, diálogos com campos são `StatefulWidget` que criam e deitam fora os controllers.
- O modo demo tem de funcionar sem servidor.
- Interface em PT-PT. Nomes técnicos em inglês.
- Migração nova `database/migrations/016-compras-fornecedores.sql`; atualizar `database/schema.sql` e `database/seed.sql`.
- Antes de cada commit: `flutter analyze` sem problemas e `flutter test` a passar (dentro de `app/`); nas tasks de API, também os testes PHP da task. Nunca `dart format` sobre ficheiros inteiros. Commits acabam com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Nunca ler nem mostrar `.env`, `app/android/key.properties` nem o `.jks`. Os testes PHP correm contra a base **do PC**.

## Review Focus

1. **Compra antiga lançada depois de uma recente** — o preço do filamento/componente fica o da compra com a data mais recente (desempate pelo id mais alto da linha), nunca o da última lançada. Teste na Task 1 (`older purchase entered later keeps the newer price`).
2. **Arredondamento dos portes repartidos** — Σ das partes = portes exatos, ao cêntimo (a última linha leva o resto). Teste na Task 1 (`shipping split sums exactly`, 3 linhas iguais com 10 € → 3,33 + 3,33 + 3,34).
3. **Editar uma compra só com uma linha mudada** — as linhas iguais ficam com o seu movimento; só a mudada ganha `reversal` + `purchase` novo; o stock final é o certo. Teste na Task 1 (`edit changes only the changed line`).
4. **Desperdício negativo ou sem acerto** — nunca um número: `grams` e `euros` a `null` com a razão. Testes na Task 2 (`waste negative is null`, `waste without adjustment is null`).
5. **Colaborador e sessões** — o colaborador recebe 403 em todas as rotas novas e no resumo; a rota antiga de compra do passo 2 responde 410 a todos. Teste na Task 3 (HTTP).

---

### Task 1: Base de dados e escritas das compras (API)

**Files:**
- Create: `database/migrations/016-compras-fornecedores.sql`
- Modify: `database/schema.sql` (tabelas novas, coluna em `filament_movements`, colunas em `fixed_costs`), `database/seed.sql` (custos fixos com `start_month` e `dates_confirmed = 1`)
- Create: `api/src/supplier_purchases.php`
- Modify: `api/src/stock.php` (sai `recordPurchase`; `filamentMovements` ordena por `created_at DESC, id DESC`, como já faz)
- Modify: `api/tests/stock-check.php` (os casos que usavam `recordPurchase` passam a usar `createSupplierPurchase`)
- Test: `api/tests/supplier-purchases-check.php` (mesmo molde do `stock-check.php`: CLI, transação, `rollBack()` sempre, PASS/FAIL, sai com o n.º de falhas)

**Interfaces:**
- Produces (`api/src/supplier_purchases.php`):
  - `splitShipping(float $shipping, array $lineValues): array` — partes por proporção, 2 casas, a última leva o resto; se Σ valores = 0, tudo 0 e a última leva os portes.
  - `createSupplierPurchase(array $data, ?int $userId): int` — devolve o id da compra.
  - `updateSupplierPurchase(int $id, array $data, ?int $userId): void`
  - `deleteSupplierPurchase(int $id, ?int $userId): void`
  - `supplierPurchases(): array` — todas, mais recentes primeiro (`purchase_date DESC, id DESC`), cada uma com `lines` e `total`.
  - `supplierPurchase(int $id): ?array`
  - `$data` = `['supplier' => string, 'purchase_date' => 'AAAA-MM-DD', 'shipping_cost' => float, 'note' => ?string, 'lines' => [['id' => ?int, 'kind' => 'filament'|'component'|'other', 'filament_id' => ?int, 'component_id' => ?int, 'description' => ?string, 'quantity' => int, 'unit_price' => float], ...]]`
  - Erros de validação: `InvalidArgumentException` com a mensagem em PT-PT; compra inexistente: `RuntimeException('Essa compra não existe.')`.

**Tabelas (nomes fixos, usados por todas as tasks):**
- `supplier_purchases(id INT UNSIGNED PK, supplier VARCHAR(80) NOT NULL, purchase_date DATE NOT NULL, shipping_cost DECIMAL(10,2) NOT NULL DEFAULT 0, note VARCHAR(255), user_id INT UNSIGNED NULL FK users ON DELETE SET NULL, created_at, updated_at)`, `INDEX (purchase_date)`.
- `supplier_purchase_lines(id INT UNSIGNED PK, purchase_id INT UNSIGNED NOT NULL FK ON DELETE CASCADE, kind ENUM('filament','component','other') NOT NULL, filament_id SMALLINT UNSIGNED NULL FK, component_id <tipo de components.id> NULL FK, description VARCHAR(120), quantity SMALLINT UNSIGNED NOT NULL, unit_price DECIMAL(10,2) NOT NULL, shipping_share DECIMAL(10,2) NOT NULL DEFAULT 0, grams DECIMAL(10,2) NULL /* filamento: quantidade × spool_weight_g do dia */, units_added INT NULL /* componente: quantidade × units_per_pack do dia */)`.
- `filament_movements` + `supplier_purchase_line_id INT UNSIGNED NULL`, FK para `supplier_purchase_lines(id) ON DELETE SET NULL`.
- `fixed_costs` + `start_month DATE NOT NULL` (dia 1 do mês), `end_month DATE NULL`, `dates_confirmed BOOLEAN NOT NULL DEFAULT FALSE`.

**Regras das escritas (decididas aqui):**
- Validação: fornecedor 1..80 caracteres depois de `trim`; data válida e não futura («A data da compra não pode ser no futuro.»); portes ≥ 0 («Os portes não podem ser negativos.»); 1..50 linhas («A compra precisa de pelo menos uma linha.»); quantidade inteira ≥ 1 (filamento ≤ 255, como no passo 2: «O número de rolos tem de estar entre 1 e 255.»); preço unitário > 0 («O preço tem de ser maior que zero.»); filamento/componente tem de existir; `other` precisa de descrição.
- Movimento de cada linha de filamento: `purchase`, `grams` = `quantity × spool_weight_g`, `spools` = quantity, `paid_price` = unit_price, `shipping_cost` = shipping_share, `supplier_purchase_line_id` = a linha, `created_at` = `NOW()` se a data da compra é hoje, senão `<data> 12:00:00`.
- Componente: `components.stock_qty += units_added`.
- Depois de cada escrita, para cada filamento/componente tocado: `refreshFilamentPrice` / `refreshComponentPrice` (funções internas) — a linha mais recente por `purchase_date DESC, line.id DESC`; filamento: `paid_price = unit_price, shipping_cost = shipping_share, spools_in_order = quantity`; componente: `pack_price = unit_price`. Sem linhas que sobrem: não mexe na ficha.
- Editar: as partes dos portes recalculam-se para todas as linhas. Uma linha existente (mesmo `id`) cujo `kind`, filamento/componente, quantidade, preço e parte dos portes ficam iguais **não** mexe no stock. Linha de filamento mudada ou retirada: `reversal` do seu movimento `purchase` vivo (o que não tem `reversal` a apontá-lo), com `created_at = NOW()`; se continua, `purchase` novo. Componente mudado ou retirado: `stock_qty -= units_added` antigo (+ novo). Linha com `id` que não é desta compra: `InvalidArgumentException`.
- Apagar: como retirar todas as linhas, depois `DELETE` da compra. `stock_qty` pode ficar negativo (o desenho aceita).
- O utilizador do `reversal`/`purchase` é o `$userId` da escrita.

**Migração 016 (ordem):** tabelas novas → coluna em `filament_movements` → colunas em `fixed_costs` (`start_month` = dia 1 do mês corrente para as linhas que existem; `dates_confirmed = 0`) → conversão das compras do passo 2: cada movimento `purchase` com `supplier_purchase_line_id IS NULL` e sem `reversal` a apontá-lo passa a uma compra «(sem fornecedor)» de uma linha (data = `DATE(created_at)`, portes = `shipping_cost` do movimento, linha com `quantity = spools`, `unit_price = paid_price`, `shipping_share = shipping_cost`, `grams = grams`), ligando o movimento à linha. Usar uma coluna temporária `legacy_movement_id` em `supplier_purchases` para o `INSERT … SELECT` e apagá-la no fim. No cabeçalho, a contagem a fazer antes no servidor: `SELECT COUNT(*) FROM filament_movements WHERE movement_type = 'purchase';`.

- [ ] **Step 1: Escrever `api/tests/supplier-purchases-check.php` com estes casos (dentro de uma transação, filamento F de teste com `spool_weight_g = 1000`, componente C com `units_per_pack = 50`):**
  - `shipping split proportional`: `splitShipping(17, [40, 300])` → `[2.00, 15.00]`
  - `shipping split sums exactly`: `splitShipping(10, [5, 5, 5])` → `[3.33, 3.33, 3.34]`
  - `shipping split zero values`: `splitShipping(4, [0])` → `[4.00]`
  - `create filament + equipment`: compra A «Bambu», `2026-01-10`, portes 17, linhas F 2 × 20 € e `other` «Impressora A1» 1 × 300 € → stock de F +2000 g; movimento com `spools 2, paid_price 20, shipping_cost 2`; F fica `paid_price 20, shipping_cost 2, spools_in_order 2`; `total` da compra = 357.
  - `older purchase entered later keeps the newer price`: compra B, `2025-12-01`, portes 0, F 1 × 25 € → stock +1000; F continua `paid_price 20`.
  - `component purchase`: compra com C 2 × 6 € → `stock_qty` +100, `pack_price 6`.
  - `edit changes only the changed line`: compra com 2 linhas de F (1 × 20 €, 1 × 22 €), portes 0; mudar só a 2.ª para 2 rolos → 1 `reversal` (−1000) e 1 `purchase` (+2000); o movimento da 1.ª linha fica sem `reversal`; stock final = +3000 face ao início do caso.
  - `delete restores stock and price`: apagar A → `reversal` −2000; F passa a `paid_price 25, shipping_cost 0, spools_in_order 1` (sobra B).
  - `delete only purchase keeps filament card`: filament G com uma só compra; apagar → os campos de preço de G ficam como estavam.
  - `rejects future date`, `rejects zero price`, `rejects empty lines`, `rejects other without description` → `InvalidArgumentException` com as mensagens acima.
  - `past date movement`: o movimento da compra B tem `created_at = '2025-12-01 12:00:00'`.

- [ ] **Step 2: Correr e ver falhar**

Run (dentro de `api/`): `php tests/supplier-purchases-check.php`
Expected: erro «Call to undefined function splitShipping» (ou FAIL), saída ≠ 0.

- [ ] **Step 3: Escrever a migração 016 e aplicá-la na base do PC; atualizar `schema.sql` e `seed.sql`**

Run: correr o ficheiro na base do PC (como nas migrações anteriores) e `SELECT COUNT(*) FROM supplier_purchases;` → o número de compras do passo 2 que havia na base do PC.

- [ ] **Step 4: Implementar `api/src/supplier_purchases.php`; tirar `recordPurchase` de `api/src/stock.php`; adaptar `api/tests/stock-check.php`**

- [ ] **Step 5: Correr e ver passar**

Run: `php tests/supplier-purchases-check.php` e `php tests/stock-check.php`
Expected: só PASS, saída 0 em ambos.

- [ ] **Step 6: Commit** — `git add database api/src api/tests` · «Compras a fornecedores: tabelas, migração 016 e escritas com testes»

---

### Task 2: As contas do investimento (API)

**Files:**
- Create: `api/src/investment.php`
- Test: `api/tests/investment-check.php` (mesmo molde)

**Interfaces:**
- Consumes: as tabelas da Task 1.
- Produces:
  - `monthsPaid(string $start, ?string $end, string $periodStart, string $current): int` — meses `AAAA-MM-01`, inclusive, de `max(start, periodStart)` a `min(end ?? current, current)`; < 0 → 0.
  - `wasteFigures(float $boughtG, float $stockG, float $soldG, float $boughtValue, int $missingAdjustments): array` → `['grams' => ?float, 'euros' => ?float, 'reason' => null|'missing_adjustments'|'negative']`; `euros = grams × boughtValue / boughtG`, 2 casas; `grams` 2 casas.
  - `investmentSummary(string $today): array` — o JSON do resumo (abaixo). `$today` = `'AAAA-MM-DD'` (a rota passa `date('Y-m-d')`).

**Resumo (forma fixa, usada pela app):**
```
{ "since": "AAAA-MM-DD"|null,            // compra mais antiga; sem compras: a encomenda mais antiga; nada: null
  "invested": { "total", "filament", "component", "other" },   // Σ quantidade × preço + parte dos portes, por tipo
  "sales", "orders_profit", "fixed_costs", "profit",           // profit = orders_profit − fixed_costs
  "recovered_pct",                                              // profit ÷ invested.total × 100, 1 casa; 0 se invested.total = 0
  "waste": { "bought_g", "stock_g", "sold_g", "grams", "euros", "reason",
             "filaments_missing_adjustment", "filaments_sold_without_purchase" } }
```
- Vendas e lucro como em `app/lib/features/orders/domain/order.dart`: canceladas contam 0; total = Σ(quantity × unit_price − discount) + shipping_charged; custo = Σ quantity × unit_cost + Σ channel_fee + shipping_paid; todas as encomendas.
- Custos fixos: Σ `monthly_value × monthsPaid(start_month, end_month, since, mês de $today)`; `since` null → 0.
- `bought_g` = Σ `grams` das linhas de filamento; `boughtValue` = Σ (quantity × unit_price + shipping_share) dessas linhas; `stock_g` = Σ de todos os movimentos; `sold_g` = Σ, nas encomendas não canceladas, `quantity × Σ variant_filaments.grams` da variante (só `variant_filaments`, **sem** somar `grams_color_2`).
- `filaments_missing_adjustment` = filamentos com linhas de compra cujo último `adjustment` (por `created_at`) não é posterior ao último `purchase` ligado a uma linha que ainda existe.
- `filaments_sold_without_purchase` = filamentos que aparecem em `variant_filaments` de variantes vendidas e não têm nenhuma linha de compra.

- [ ] **Step 1: Escrever os testes**
  - `months full period`: `monthsPaid('2026-03-01', null, '2026-01-01', '2026-11-01')` → 9
  - `months clipped by period start`: `monthsPaid('2025-06-01', '2026-02-01', '2026-01-01', '2026-11-01')` → 2
  - `months ended before period`: `monthsPaid('2025-01-01', '2025-06-01', '2026-01-01', '2026-11-01')` → 0
  - `months future start`: `monthsPaid('2026-12-01', null, '2026-01-01', '2026-11-01')` → 0
  - `waste ok`: `wasteFigures(3000, 800, 1900, 67, 0)` → grams 300, euros 6.70, reason null
  - `waste negative is null`: `wasteFigures(1000, 500, 700, 20, 0)` → grams null, euros null, reason `negative`
  - `waste without adjustment is null`: `wasteFigures(3000, 800, 1900, 67, 2)` → null, null, `missing_adjustments`
  - `summary deltas`: numa transação, ler `investmentSummary('2026-11-28')`, criar a compra A da Task 1 (portes 17, F 2 × 20, impressora 300) e ler de novo → `invested.total` +357, `invested.filament` +42, `invested.other` +315, `waste.bought_g` +2000.
  - `summary sold grams once`: numa transação, criar uma variante com `variant_filaments` 30 g + 10 g e `grams_color_2 = 10`, e uma encomenda não cancelada com 2 unidades → `waste.sold_g` sobe 80 (não 100).
  - `summary cancelled order counts zero`: a mesma encomenda passada a `cancelled` → `sales` e `sold_g` voltam ao valor antes.

- [ ] **Step 2: Correr e ver falhar** — `php tests/investment-check.php` → função não definida, saída ≠ 0.
- [ ] **Step 3: Implementar `api/src/investment.php`**
- [ ] **Step 4: Correr e ver passar** — `php tests/investment-check.php` → só PASS, saída 0.
- [ ] **Step 5: Commit** — «Investimento: contas do resumo (investido, retorno, desperdício) com testes»

---

### Task 3: Rotas da API

**Files:**
- Create: `api/routes/supplier_purchases.php` (e ligá-lo em `api/public/index.php`, como as outras)
- Modify: `api/routes/stock.php` (`POST /api/filaments/{id}/purchases` → 410), `api/src/stock.php` (`filamentStocks` só com filamentos com ≥ 1 movimento: `HAVING COUNT(m.id) > 0`), `api/routes/costs.php` (custos fixos com as datas)
- Test: `api/tests/supplier-purchases-http-check.php` (molde do `stock-http-check.php`: precisa da API com `php -S localhost:8080 -t public`, cria e apaga um utilizador admin e um colaborador temporários, PASS/FAIL, saída = falhas)

**Interfaces:**
- Consumes: Task 1 (`createSupplierPurchase`, `updateSupplierPurchase`, `deleteSupplierPurchase`, `supplierPurchases`, `supplierPurchase`), Task 2 (`investmentSummary`).
- Produces (a app usa estes nomes):
  - `GET /api/supplier-purchases` → 200, lista (cada compra: `id, supplier, purchase_date, shipping_cost, note, total, lines[]`; cada linha: `id, kind, filament_id, component_id, description, quantity, unit_price, shipping_share`)
  - `POST /api/supplier-purchases` → 201 com a compra; 422 com a mensagem da validação
  - `PUT /api/supplier-purchases/{id}` → 200 com a compra; 404 «Essa compra não existe.»; 422
  - `DELETE /api/supplier-purchases/{id}` → 204; 404
  - `GET /api/investment-summary` → 200 com o resumo da Task 2
  - `POST /api/filaments/{id}/purchases` → 410 «As compras registam-se agora em Custos e preços → Compras a fornecedores.»
  - Custos fixos: colunas `start_month` (string `AAAA-MM-01`), `end_month` (string ou null), `dates_confirmed` (bool); `start_month` obrigatório; `end_month` anterior a `start_month` → 422 «O mês de fim não pode ser antes do mês de início.» (se o `tableRoutes` não tiver onde validar, escrever o POST/PUT de `fixed-costs` à mão no mesmo ficheiro).

- [ ] **Step 1: Escrever o teste HTTP** — casos: sem sessão → 401 nas 5 rotas novas; colaborador → 403 nas 5; admin: POST válido → 201 e o `total` certo; POST com preço 0 → 422 com a mensagem; PUT → 200; GET lista contém a compra; DELETE → 204 e depois PUT → 404; resumo → 200 com as chaves `invested`, `waste`, `recovered_pct`; rota antiga → 410; custo fixo com fim antes do início → 422. Tudo o que cria, apaga no fim.
- [ ] **Step 2: Correr e ver falhar** (API a correr) — `php tests/supplier-purchases-http-check.php` → FAIL (404 nas rotas novas).
- [ ] **Step 3: Implementar as rotas e as mudanças em `stock.php` e `costs.php`**
- [ ] **Step 4: Correr e ver passar** — `php tests/supplier-purchases-http-check.php`, `php tests/stock-http-check.php` (adaptar os casos da compra antiga para esperar 410), `php tests/supplier-purchases-check.php`, `php tests/investment-check.php`, `php tests/stock-check.php` → só PASS, saída 0.
- [ ] **Step 5: Commit** — «Compras a fornecedores: rotas, resumo do investimento e rota antiga de compra fechada»

---

### Task 4: App — domínio, repositórios e custos fixos com datas

**Files:**
- Create: `app/lib/features/purchases/domain/supplier_purchase.dart` (Freezed), `app/lib/features/purchases/domain/investment_summary.dart` (Freezed), `app/lib/features/purchases/domain/purchase_repository.dart`, `app/lib/features/purchases/data/api_purchase_repository.dart`, `app/lib/features/purchases/data/demo_purchase_repository.dart`, `app/lib/features/purchases/presentation/purchases_providers.dart`
- Modify: `app/lib/features/costs/domain/fixed_cost.dart` (+ `startMonth`, `endMonth`, `datesConfirmed`, `isActiveIn`), o repositório Demo dos custos fixos (datas nos exemplos), `app/lib/features/stock/domain/stock_repository.dart` e os dois repositórios do stock (sai `recordPurchase` da interface; o Demo ganha `addPurchase(...)`, fora da interface, para o demo das compras encher o stock; a lista do stock demo só mostra filamentos com movimentos)
- Test: `app/test/features/purchases/supplier_purchase_test.dart`, `app/test/features/purchases/demo_purchase_repository_test.dart`, `app/test/features/costs/fixed_cost_test.dart`

**Interfaces:**
- Produces:
  - `enum PurchaseLineKind { filament, component, other }` (JSON `"filament"`, `"component"`, `"other"`)
  - `SupplierPurchaseLine({int? id, required PurchaseLineKind kind, int? filamentId, int? componentId, String? description, required int quantity, required double unitPrice, @Default(0) double shippingShare})` com `double get value => quantity * unitPrice`
  - `SupplierPurchase({required int id, required String supplier, required DateTime purchaseDate, required double shippingCost, String? note, required double total, required List<SupplierPurchaseLine> lines})`
  - `InvestmentSummary` com os campos do resumo da Task 2 em camelCase (`since` `DateTime?`, `invested` com `total/filament/component/other`, `sales`, `ordersProfit`, `fixedCosts`, `profit`, `recoveredPct`, `waste` com `boughtG, stockG, soldG, grams?, euros?, reason?, filamentsMissingAdjustment, filamentsSoldWithoutPurchase`)
  - `abstract interface class PurchaseRepository { Future<List<SupplierPurchase>> fetchPurchases(); Future<SupplierPurchase> createPurchase(SupplierPurchase draft); Future<SupplierPurchase> updatePurchase(SupplierPurchase draft); Future<void> deletePurchase(int id); Future<InvestmentSummary> fetchInvestmentSummary(); }` (no `createPurchase`, o `id` e o `total` do rascunho são ignorados)
  - Providers: `purchaseRepositoryProvider` (Demo/Api por `demoModeProvider`), `supplierPurchasesProvider` (`FutureProvider<List<SupplierPurchase>>`), `investmentSummaryProvider` (`FutureProvider<InvestmentSummary>`), `supplierNamesProvider` (os fornecedores já usados, sem repetidos, por ordem alfabética, tirados de `supplierPurchasesProvider`)
  - `FixedCost.startMonth` (`DateTime`, dia 1), `endMonth` (`DateTime?`), `datesConfirmed` (`bool`, por omissão `false`); `bool isActiveIn(int year, int month)` = início ≤ mês e (sem fim ou fim ≥ mês). JSON `start_month`/`end_month` como `"AAAA-MM-01"`.
  - Demo: 3 compras de exemplo (uma com filamento e embalagens, uma com a impressora, uma antiga de 2025), cada uma lançada no `DemoStockRepository.addPurchase`; `fetchInvestmentSummary` calcula o investido pelas compras do demo e as vendas/lucro pelas encomendas do demo (getters de `Order`); o desperdício do demo pode ser um exemplo fixo coerente (`grams = bought − stock − sold`).

- [ ] **Step 1: Testes**
  - `supplier_purchase_test`: `fromJson` de uma compra com 2 linhas (valores com DECIMAL como números) → campos certos, `kind` certo, `purchaseDate` certa; `toJson` envia `purchase_date` como `"AAAA-MM-DD"` e as linhas com `kind` em texto.
  - `fixed_cost_test`: início 2026-03, sem fim → `isActiveIn(2026, 2)` false, `(2026, 3)` true, `(2027, 1)` true; com fim 2026-05 → `(2026, 5)` true, `(2026, 6)` false.
  - `demo_purchase_repository_test`: criar uma compra com 2 rolos de um filamento → `fetchStock` do demo sobe 2 × peso do rolo; apagar → volta; `fetchInvestmentSummary().invested.total` sobe e desce o total da compra.
- [ ] **Step 2: Correr e ver falhar** — `flutter test test/features/purchases test/features/costs/fixed_cost_test.dart` → erros de compilação (tipos por existir).
- [ ] **Step 3: Implementar; `dart run build_runner build`**
- [ ] **Step 4: Correr e ver passar** — os mesmos testes, depois `flutter analyze` e `flutter test` → tudo verde (o `stock_screens_test` e o `demo_stock_repository_test` adaptados à saída de `recordPurchase`).
- [ ] **Step 5: Commit** — «App: compras a fornecedores (domínio, Demo e Api), custos fixos com datas»

---

### Task 5: App — separador «Compras a fornecedores» e Stock sem compra

**Files:**
- Create: `app/lib/features/purchases/presentation/purchases_tab.dart`, `app/lib/features/purchases/presentation/widgets/purchase_form_dialog.dart`
- Modify: `app/lib/features/costs/presentation/costs_screen.dart` (separador novo entre «Embalagens e componentes» e «Portes de envio»), `app/lib/features/stock/presentation/stock_screen.dart` (sai o botão «Registar compra»; texto do ecrã vazio), apagar `app/lib/features/stock/presentation/widgets/purchase_dialog.dart`
- Test: `app/test/features/purchases/purchases_tab_test.dart`, adaptar `app/test/features/stock/stock_screens_test.dart`

**Interfaces:**
- Consumes: Task 4 (`PurchaseRepository`, providers, `SupplierPurchase`, `SupplierPurchaseLine`, `PurchaseLineKind`), `filamentsProvider`, `componentsProvider`.
- Produces: `PurchasesTab` (widget do separador); `Future<bool?> showPurchaseFormDialog(BuildContext context, {SupplierPurchase? purchase})`.

**Ecrã (decidido aqui; aspeto como os outros separadores):**
- Lista: data (dd/mm/aaaa), fornecedor, n.º de linhas, total com `euro()`; botão «Registar compra»; tocar abre a edição. Vazio: «Ainda não há compras. Lança também as antigas, com a data verdadeira.»
- Formulário: fornecedor (texto com sugestões de `supplierNamesProvider`), data (seletor; não deixa o futuro), portes, nota; linhas com um seletor de tipo («Filamento», «Embalagem ou componente», «Equipamento ou outro»); por tipo: filamento + «Rolos» + «Preço por rolo»; componente + «Packs» + «Preço por pack»; «Descrição» + «Quantidade» + «Preço unitário». Mostra «Total: X €» ao vivo (Σ + portes). Botões «Apagar compra» (só na edição, com confirmação), «Cancelar», «Gravar».
- Validação na app com as mesmas mensagens da API (Task 1).
- Ao editar ou apagar, se as gramas de algum filamento mudam, antes de gravar: «O stock de <filamento> muda <±X g>. Se já pesaste depois desta compra, faz um acerto novo.» (Continuar / Voltar). Mostra-se sempre que as gramas mudam (a app não sabe quando foi o último acerto).
- Depois de gravar/apagar: `ref.invalidate` de `supplierPurchasesProvider`, `investmentSummaryProvider`, `filamentsProvider`, `componentsProvider` e dos providers do stock.
- Stock vazio: «Ainda não há filamento no stock. Lança as compras em Custos e preços → Compras a fornecedores (também as antigas) e depois faz o acerto na balança.»

- [ ] **Step 1: Testes de widget (modo demo)** — `purchases_tab_test`: a lista mostra as 3 compras do demo com o total; registar uma compra com 1 linha de filamento (2 rolos × 20 €, portes 5) → aparece na lista com «45,00 €»; gravar com preço 0 → mostra «O preço tem de ser maior que zero.» e não grava; editar e mudar os rolos → aparece o aviso «O stock de … muda». `stock_screens_test`: não há «Registar compra»; com o stock demo vazio aparece o texto do ecrã vazio.
- [ ] **Step 2: Correr e ver falhar** — `flutter test test/features/purchases/purchases_tab_test.dart test/features/stock/stock_screens_test.dart`
- [ ] **Step 3: Implementar**
- [ ] **Step 4: Correr e ver passar** — os mesmos, depois `flutter analyze` e `flutter test`.
- [ ] **Step 5: Commit** — «App: separador Compras a fornecedores; a compra sai do Stock»

---

### Task 6: App — custos fixos com datas, Dashboard do mês e cartão do investimento

**Files:**
- Modify: `app/lib/features/costs/presentation/tabs/margins_tab.dart` (e o widget `FixedCostsCard`: campos «Mês de início» e «Mês de fim (se foi cancelado)»; aviso), `app/lib/features/dashboard/presentation/dashboard_screen.dart`
- Create: `app/lib/features/dashboard/presentation/investment_card.dart`
- Test: `app/test/features/dashboard/investment_card_test.dart`, `app/test/features/costs/fixed_costs_dates_test.dart`

**Interfaces:**
- Consumes: `FixedCost.isActiveIn`, `datesConfirmed` (Task 4); `investmentSummaryProvider`, `InvestmentSummary` (Task 4).
- Produces: `InvestmentCard` (widget).

**Regras:**
- Custos fixos: gravar um custo envia `dates_confirmed: true`. Enquanto houver algum com `datesConfirmed == false`, o cartão mostra no topo: «Confirma o mês de início de cada custo fixo (entraram todos como <mês atual>). Sem isto o retorno no Dashboard fica errado.»
- Dashboard do mês: os custos fixos tirados ao lucro são só os `isActiveIn(now.year, now.month)`.
- `InvestmentCard`: só com `user.isAdmin`; título «Investimento e retorno», «desde <mês/ano de since>» (ou «sem compras lançadas» se `since == null`); linhas «Investido» (com «filamento · embalagens e componentes · equipamento e outros»), «Vendas», «Lucro» (com «já tira X € de custos fixos»), «Recuperado X % do investido»; «Desperdício» = «<g> g ≈ <€>» com a nota «comprado − em stock − vendido; as vendas antigas contam a receita de hoje». Com `reason == 'missing_adjustments'`: «—» e «falta acertar N filamentos»; com `'negative'`: «—» e «faltam compras ou o acerto». Se `filamentsSoldWithoutPurchase > 0`: «N filamentos vendidos sem compra lançada». Erro ao carregar: «—» e o botão de tentar de novo (como no histórico do stock), nunca 0 €.

- [ ] **Step 1: Testes** — `investment_card_test` (provider substituído por valores fixos): mostra «Recuperado 30,0 %» quando `recoveredPct = 30`; `reason = 'negative'` → mostra «—» e «faltam compras ou o acerto», e não mostra gramas; `reason = 'missing_adjustments'`, 2 → «falta acertar 2 filamentos»; utilizador colaborador → o cartão não aparece no Dashboard. `fixed_costs_dates_test` (demo): um custo com `datesConfirmed = false` → aparece o aviso; depois de gravar com um mês → o aviso sai; o lucro do mês no Dashboard não tira um custo com fim no mês passado.
- [ ] **Step 2: Correr e ver falhar**
- [ ] **Step 3: Implementar**
- [ ] **Step 4: Correr e ver passar** — os mesmos, `flutter analyze`, `flutter test`.
- [ ] **Step 5: Commit** — «App: custos fixos com mês de início e fim; cartão Investimento e retorno»

---

### Task 7: Documentação

**Files:**
- Modify: `docs/architecture.md` (tabelas, rotas, ecrãs novos; o estado), `CLAUDE.md` (Por fazer / Feito: a funcionalidade, as provas `php tests/supplier-purchases-check.php`, `investment-check.php`, `supplier-purchases-http-check.php`; a ordem do primeiro uso: compras antigas, depois o acerto; confirmar as datas dos custos fixos)

- [ ] **Step 1: Escrever; conferir que cada rota e cada tabela nomeadas existem** (`grep` dos nomes no código)
- [ ] **Step 2: Commit** — «Docs: compras a fornecedores, investimento e retorno»

---

### Task 8: Publicar (só com aprovação NOVA do Rui)

Como no passo 2 (cópia da base antes, hashes contra o Git, `.bak`, conferir a web sem `?v` aleatório):

- [ ] Cópia manual da base: `~/backups-db/cubicodesign-manual-<data>-antes-016.sql.gz`
- [ ] `SHOW CREATE TABLE components;` (id tem de ser SMALLINT UNSIGNED)
- [ ] Contar antes (só compras não anuladas): `SELECT COUNT(*) FROM filament_movements WHERE movement_type = 'purchase' AND NOT EXISTS (SELECT 1 FROM filament_movements r WHERE r.reverses_id = filament_movements.id);` e mostrar ao Rui
- [ ] Correr a 016 no phpMyAdmin (se falhar a meio: repor a cópia, não remendar; publicar a API nova logo a seguir, sem usar a app no intervalo); conferir `SELECT COUNT(*) FROM supplier_purchases` = a contagem acima e `SELECT COUNT(*) FROM filament_movements WHERE movement_type='purchase' AND supplier_purchase_line_id IS NULL AND NOT EXISTS (SELECT 1 FROM filament_movements r WHERE r.reverses_id = filament_movements.id)` = 0 (só as não anuladas)
- [ ] API pelo File Manager (`src/supplier_purchases.php`, `src/investment.php`, `src/stock.php`, `routes/supplier_purchases.php`, `routes/stock.php`, `routes/costs.php`, `public/index.php`), hashes iguais ao Git
- [ ] Web: `flutter build web --dart-define=API_URL=https://api.fazendasubmersa.pt/api`, `dart run tool/cache_bust.dart`, zip com `tar.exe`, upload, extrair, conferir
- [ ] Rotas novas dão 401 sem sessão; lembrar o Rui de confirmar as datas dos custos fixos e lançar as compras antigas antes do acerto
