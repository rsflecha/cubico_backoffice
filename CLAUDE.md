# CLAUDE.md — CubicoDesign3D Backoffice

Instruções para o Claude Code. São lidas no início de cada sessão.

## O projeto

Backoffice da loja de impressão 3D **CubicoDesign3D** (vendas na Etsy, Instagram, Facebook e em mão).
Gere encomendas, produção (quadro kanban), produtos e variantes com a calculadora de custo,
custos e preços, clientes e utilizadores com dois papéis. É também o **primeiro projeto de
portfólio** do Rui, que acabou um curso de Flutter em outubro de 2026.

- **Documento de decisões:** `docs/cubico-backoffice.md` — âmbito, ecrãs, permissões, base de dados, plano.
  Segue-o, e avisa quando um pedido for contra ele.
- **Arquitetura:** `docs/architecture.md` — atualizar no fim de cada fatia ou módulo.
- **Desenhos dos ecrãs:** `docs/ecras/`.

## Como trabalhar com o Rui (importante)

- **Responder sempre em português de Portugal.**
- Ele está a **aprender**: explica passo a passo, com palavras simples, o porquê de cada mudança.
  Conceitos novos (do Dart, do Flutter, do PHP, do SQL) explicam-se na primeira vez que aparecem.
- Por omissão, **ele escreve o código** e tu explicas, revês e ajudas quando encrava.
  Se ele pedir, fazes tu as alterações; nesse caso, mostra o que mudou e explica.
- Nas revisões: aponta primeiro o que está errado ou é má prática, explica porquê, e mostra só o excerto a corrigir.
- **Uma coisa de cada vez.** Dividir trabalho grande em passos pequenos, testados um a um.
- Pergunta as versões dos pacotes antes de explicar algo que mude entre versões (Riverpod, GoRouter…).
- Antes de cada commit: `flutter analyze` sem problemas e `flutter test` a passar.

## Prioridades

- Se uma skill contrariar este ficheiro, segue este ficheiro. Usa as skills só como referência para explicar e rever. Não escrevas ficheiros completos.

## Segurança

- **Nunca ler, mostrar nem copiar o conteúdo dos ficheiros `.env`** (palavras-passe da base de dados, segredo JWT).
  Para os ajudar a configurar, pede só os nomes das variáveis, sem os valores. O modelo está em `api/.env.example`.
- Nunca juntar segredos ao código nem ao Git. O repositório é **público**.
- Na API, os valores do utilizador entram **sempre** por `?` (consultas preparadas). Nunca juntar texto ao SQL.

## Estrutura

```
cubico_backoffice/
├── app/        a app Flutter (Windows, Android e web)
├── api/        a API em PHP 8.3+ com Slim 4
├── database/   schema.sql, seed.sql e migrations/
└── docs/       documento de decisões, arquitetura, ecrãs, capturas
```

## Comandos

App (dentro de `app/`):
- `flutter run -d windows` — com a API do PC (`http://localhost:8080/api`)
- `flutter run -d chrome` — a versão web, com a API do PC
- `flutter run -d windows --dart-define=API_URL=https://api.fazendasubmersa.pt/api` — com o servidor
- `dart run build_runner build` — depois de mudar modelos Freezed
- `flutter analyze` · `flutter test`
- `flutter build windows|web --dart-define=API_URL=https://api.fazendasubmersa.pt/api`
- Depois de `flutter build web`, SEMPRE: `dart run tool/cache_bust.dart` (põe `?v=` no flutter_bootstrap.js, no main.dart.js, no passkeys.js e no push.js; o nginx do alojamento guarda os .js antigos e não se limpa; só o index.html chega fresco)

API (dentro de `api/`):
- `php -S localhost:8080 -t public` (ou o `iniciar-api.bat`)
- `composer install` · `php bin/create-user.php`

## Convenções da app (Flutter)

- **Técnico em inglês** (código, nomes, base de dados, API); **só a interface em português de Portugal**.
- `import 'package:material_ui/material_ui.dart';` — **nunca** `package:flutter/material.dart`.
- Imports sempre `package:cubico_backoffice/...`, nunca relativos.
- **Aspas duplas** no código; plicas só nos imports.
- Dinheiro sempre com `euro()` e `euroPer()` de `core/formatting.dart` (vírgula decimal); campos com `decimalField()` e `parseDecimal()`.
- Estado: Riverpod 3 (`Notifier`, `FutureProvider`); estado local de um ecrã com `setState`.
- Navegação: GoRouter 18 com `StatefulShellRoute.indexedStack`; `redirect` faz de porteiro (sessão e papéis).
- Pastas por funcionalidade: `features/<x>/domain` (modelos e contratos), `data` (`Demo…` e `Api…`), `presentation`.
- **Cada placa de repositório escolhe** `Demo…` ou `Api…` pelo `demoModeProvider`. O modo demo tem de continuar a funcionar sem servidor.
- Permissões nos ecrãs: `user.canSeeCosts` e `user.isAdmin`; na dúvida, esconder. A API também protege.
- Formulários: rascunho do modelo (`_draft()`), validação com `_problem()`, `try`/`catch` ao gravar, `mounted` depois de cada `await`.
- Janelas com campos de texto: o próprio diálogo é um `StatefulWidget` que cria e deita fora os seus controllers (nunca `dispose` logo a seguir a um `showDialog`).
- Num `DataTable`, coluna e célula condicionais levam **o mesmo** `if`.
- Fora do `build`, para dados que podem não ter chegado: `await ref.read(xProvider.future)`.
- Material 3; tema em `app/theme.dart` (`AppColors`, `AppTextStyles`).

## Convenções da API (PHP)

- `public/index.php` junta tudo; `src/` (db, helpers, auth, tables, costs, cors); `routes/` um ficheiro por módulo.
- Porteiros `$requireAuth` e `$requireAdmin`; no Slim o último `add` corre primeiro: `->add($requireAdmin)->add($requireAuth)`.
- `typed()` converte DECIMAL e BOOLEAN antes de responder; `fail()` responde com mensagens em português.
- Transações quando se grava em várias tabelas. As contas oficiais (custo, taxas, portes) são feitas na API (`src/costs.php`).
- O colaborador nunca recebe custos, taxas nem portes pagos.
- Login com limite de tentativas (`src/login_limit.php`, migração 011): 5 falhas por email ou 30 por IP em 15 minutos dão 429. O Face ID conta só pelo IP. Entrar bem limpa as falhas do email, não as do IP.
- Mudanças a bases de dados existentes: nova migração em `database/migrations/` (numerada), e atualizar `schema.sql`/`seed.sql`.

## Servidor (alojamento cPanel)

- API em `https://api.fazendasubmersa.pt` (pasta `repositories/cubico_backoffice/api/public`); app web em `https://app.fazendasubmersa.pt` (pasta `apps/backoffice-web`).
- **PHP 8.3 no servidor** (o PC tem 8.4): o `composer.json` tem `config.platform.php = 8.3.0`. Não usar funcionalidades só do 8.4.
- Sem terminal nem SSH. O "Update from Remote" do Git Version Control está a falhar: as mudanças da API vão pelo **File Manager**. A pasta `vendor` e o `.env` vão à mão.
- O `.htaccess` da `apps/backoffice-web` (só no servidor, não vem na build) manda `Cache-Control: no-cache` no index, `flutter_bootstrap.js` e `main.dart.js`: o browser vai sempre buscar a versão nova. O nginx do alojamento ignora isto e guarda o `main.dart.js` e o `flutter_bootstrap.js` muito tempo (não se limpa: `ea-nginx` não está na conta); por isso o `tool/cache_bust.dart` muda-lhe o endereço a cada build. Para conferir a web publicada, pedir os ficheiros SEM `?v=` aleatório e com `--compressed`, como um browser.
- Publicar a web (lições de 2026-11-28): o zip faz-se com `C:\Windows\System32\tar.exe -a -c -f web.zip -C build/web --exclude=canvaskit .` — no Git Bash, `tar.exe` é o GNU tar e faz um .tar com nome .zip; o "extract" do cPanel responde 1 (OK) e não extrai nada (ler o `output`). E nunca pedir os `?v=<versão nova>` antes de os ficheiros estarem no servidor: o nginx guarda o ficheiro antigo nesse endereço (aconteceu: corrigido com `?v=99ab5283b`).
- Cabeçalhos de segurança (2026-11-20): na API vêm do `public/.htaccess` (o do servidor tem também um bloco do cPanel que não está no Git: juntar, nunca substituir); na web, um bloco "Cubico — segurança" no `.htaccess` da `apps/backoffice-web` (só no servidor). `/api/health/db` pede sessão.
- Lembra o Rui de que `app.fazendasubmersa.pt` usa a **base de dados verdadeira** da loja; para testes, usar a API do PC.

## Decisões a respeitar

- Encomendas canceladas contam 0 € recebidos, 0 € de custo e 0 € de lucro.
- Cada linha de encomenda guarda a "fotografia" do preço, do custo e da taxa do dia da venda.
- Cores na encomenda (`colors_per_piece`): 1 ou 2 = o cliente escolhe (custo pela cor escolhida); 0 = fixas em cada variante (suporte F1): a receita (`variant_filaments`) tem as cores e as gramas de cada uma, a encomenda não pede cor e o custo é a receita cor a cor. Gravar o produto só reescreve as outras variantes quando as cores são à escolha.
- Envios: Portugal por CTT Correio Registado; estrangeiro (só Etsy) por CTT Correio Azul Internacional. Preços base de 2026, por zona e escalão.
- Custos fixos mensais (Etsy Plus, Claude Pro…) não entram no lucro das encomendas: o Dashboard tira-os ao lucro do mês.
- SKU automático: CD3-<código da categoria>-01; variantes com nome = produto + número pela ordem de criação (CD3-SUP-01-01, -02…; mudar o nome não muda o SKU; números não se reaproveitam; migração 008). Variantes são nomes (Hamilton, Verstappen), não filamentos; "Modelo único" = sem nome. Regras iguais em `api/src/sku.php` e `app/…/domain/sku.dart`. Só se apagam se nunca foram vendidas.

## Por fazer

- Etsy (2026-11-25): deck box ligado. Faltam as variantes e o porta-chaves, adiados por decisão do Rui.
  O porta-chaves fica fora até segunda ordem; enquanto o anúncio estiver ativo, uma venda dele
  NÃO entra nas Encomendas (o recibo fica "por associar", `etsy_sync.php`) — desativá-lo na Etsy.
- Face ID / impressão digital (passkeys, migração 010): feito só para o site (browser), provado num iPhone verdadeiro a 2026-11-19. A APK fica para uma 2.ª fase (outro pacote); a app de Windows não precisa (decisão do Rui). Ativar pede a palavra-passe; mudá-la ou repô-la apaga as passkeys.
- Compras a fornecedores: (1) mês de início dos custos fixos confirmado e (2) compras antigas lançadas — feitos pelo Rui (confirmado a 2026-12-01). Falta (3): o acerto por pesagem no Stock, deixado para o fim (decisão do Rui a 2026-12-02).
- Stock de filamento (passo 3, pelo Rui, deixado para o fim por decisão dele a 2026-12-02): tara do carretel vazio FEITA (212 g, preenchida pelo Rui a 2026-12-09); FALTA o acerto inicial de cada filamento (Stock → filamento → Acertar). Até lá, o stock e o desperdício do cartão «Investimento e retorno» não são de confiança. O ecrã Stock existe na web e, desde a v0.3.3, no Windows e na APK.
- Vinted: taxas a 0 no canal (2026-12-02) até o Rui confirmar o que a Vinted cobra; preencher em Custos e preços → Taxas.
- Impressora Bambu Lab A1: só depois da Etsy. O Rui usa a app Bambu Handy, por isso o "Developer Mode" está fora de questão; a opção seria a nuvem da Bambu (não oficial).

## Feito (2026-11)

- v0.3.0 publicada (Windows e Android) a 2026-11-16, ligada à API do servidor.
- v0.3.1 a 2026-11-22: associar à mão um artigo da Etsy a uma variante (migração 012, `etsy_links`; a sincronização procura SKU → associação → anúncio) e cartão Histórico no detalhe da encomenda (`order_events`, `GET /api/orders/{id}/events`). Conferir os SKU pela linha de comandos: `api/bin/etsy-listings-check.php` (sai com 1 se houver artigos por ligar).
- v0.3.2 a 2026-11-26: gramas com décimas no Windows e na APK; 1.ª APK com a chave própria (obriga a desinstalar a antiga). Notas em `docs/release-v0.3.2.md`, ficheiros em `dist/`.
- v0.3.3 a 2026-12-01: Windows e APK ao nível da web (Stock, compras a fornecedores com desconto, custos fixos com meses, design «Oficina da marca», Dashboard v2 com KPIs clicáveis, morada de envio, «Deve ter acabado»). Mesma chave da v0.3.2: instala por cima. Notas em `docs/release-v0.3.3.md`, ficheiros em `dist/`, tag `v0.3.3`. APK provada no emulador (instala, abre, Dashboard no modo demo).
- v0.3.4 a 2026-12-02: Windows e APK com a Vinted e o responsivo revisto (versão certa nas Definições). Mesma chave: instala por cima. Notas em `docs/release-v0.3.4.md`, ficheiros em `dist/`, tag `v0.3.4`. APK provada no emulador (instala, abre, Dashboard e «Criar encomenda» com a Vinted no modo demo).
- APK assinada com chave própria (2026-11-25): `C:\Users\PC\chaves-android\cubico-upload.jks` (alias `cubico`),
  lida do `app/android/key.properties` (fora do Git; nunca ler nem mostrar). Sem esse ficheiro a build usa a
  chave de testes. Conferir: `apksigner verify --print-certs` → `CN=Rui Santos`. A 1.ª APK com esta chave
  obriga a desinstalar a antiga (chave de testes) em cada telemóvel. Perder o .jks = nunca mais atualizar a app.
- Etsy ligada e sozinha: tarefa agendada do cPanel a cada 15 minutos (`api/bin/etsy-sync.php`).
- Cópia automática da base todas as noites (`api/bin/db-backup.php`, tarefa agendada do cPanel): `~/backups-db/cubicodesign-auto-AAAAMMDD-HHMM.sql.gz`, guardadas 14 dias; as cópias feitas à mão (outro nome) nunca se apagam. Repor: phpMyAdmin → Importar. Provado no PC: reposta numa base nova, contagem e checksum iguais nas 35 tabelas.
- Encomenda paga vai sozinha para produção; taxas da Etsy como a Etsy as cobra. Provado com a primeira venda verdadeira da Etsy (confirmado pelo Rui a 2026-11-25).
- Clientes: telemóvel validado e localidade pelo código postal (tabela `postal_codes`, migração 005).
- Android com permissão de internet; versão web, iPad e iPhone revistos.
- Gramas com 2 casas decimais (migração 014, 2026-11-26): 86,4 g já não se grava como 86 g. Passo 1 do stock de filamento (`docs/superpowers/specs/2026-11-26-stock-filamento-design.md`). A v0.3.1 (Windows e APK) lê as gramas sem décimas e, se gravar uma variante, corta-as: só a v0.3.2 ou a web devem editar produtos.
- Stock de filamento, passo 2 (publicado na API e na web a 2026-11-27; cópia da base antes: `~/backups-db/cubicodesign-manual-20261127-antes-015.sql.gz`): ecrã Stock (lista, histórico, registar compra, acertar pesando com o carretel), migração 015 (`filament_movements`; stock = soma dos movimentos, que nunca se editam) e a tara "Carretel vazio" em Custos e preços → Filamentos (`empty_spool_g`; oferece copiar para a mesma marca). GET (stock, histórico): qualquer sessão, sem preços para o colaborador; POST (compras, acertos): só administrador. O preço da compra é por rolo. Provas, dentro de `api/`: `php tests/stock-check.php` (contas; numa transação com rollback, a base fica igual) e `php tests/stock-http-check.php` (rotas; precisa da API a correr com `php -S localhost:8080 -t public`; cria e apaga um utilizador temporário). Ambas imprimem PASS/FAIL e saem com o número de falhas (0 = bem). Ainda sem consumo automático pela produção.
- Compras a fornecedores (2026-11-28, publicado na API e na web a 2026-11-28; cópia da base antes: `~/backups-db/cubicodesign-manual-20261128-antes-016.sql.gz`; web antiga em `~/apps/backoffice-web-old-20261127`; detalhe em `docs/architecture.md` e no spec `docs/superpowers/specs/2026-11-28-compras-fornecedores-design.md`): migração 016 (`supplier_purchases`, `supplier_purchase_lines`, `fixed_costs.start_month/end_month/dates_confirmed`); rotas `/api/supplier-purchases` e `GET /api/investment-summary` (só administrador); a linha de filamento cria o movimento `purchase` do Stock e a de componente soma ao `stock_qty`; `POST /api/filaments/{id}/purchases` responde 410; o Stock só lista filamentos com movimentos. O preço pago, os portes e os rolos da encomenda de um filamento vêm **só** das compras: a ficha (separador Filamentos) já não os tem e o `PUT /api/filaments/{id}` ignora-os; um filamento novo conta pelo preço normal até à primeira compra (publicado na API e na web a 2026-11-28; cópias `api/src/tables.php.bak-20261128-b`, `api/routes/costs.php.bak-20261128-b` e `~/apps/backoffice-web-old-20261128`). App: separador Compras a fornecedores, cartão "Investimento e retorno" no Dashboard, custos fixos com mês de início e fim. Provas, dentro de `api/`: `php tests/supplier-purchases-check.php`, `php tests/investment-check.php` e `php tests/supplier-purchases-http-check.php` (esta com a API a correr).
- Desconto nas compras a fornecedores (2026-11-29, publicado na API e na web, versão f7d8d842; cópia da base antes: `~/backups-db/cubicodesign-manual-20261129-antes-017.sql.gz`; cópias `api/src/supplier_purchases.php.bak-20261129`, `api/src/investment.php.bak-20261129` e `~/apps/backoffice-web-old-20261129-d`; spec `docs/superpowers/specs/2026-11-29-desconto-compras-design.md`): migração 017 (`supplier_purchases.discount`). Decisão do Rui: o desconto é um campo à parte e só baixa o total da compra e o total investido (cartão: «descontos −X €»); NÃO mexe no preço por rolo, na ficha dos filamentos, no custo das peças nem no Stock. A v0.3.2 (Windows e APK) não tem o campo; a v0.3.3 já tem (editar na v0.3.2 mantém o desconto: a API guarda-o quando o campo não vem).
- Dashboard (2026-11-28, publicado na web; web anterior em `~/apps/backoffice-web-old-20261128-b`): «atrasada» compara dias (no dia do prazo ainda está a tempo; `Order.isOverdueAt`); «Precisam de atenção» inclui as prontas atrasadas (`dashboard/domain/attention.dart`). Crítica pela skill dashboard-design acabada a 2026-11-29 (publicada na web, versão de0dd461; web anterior em `~/apps/backoffice-web-old-20261129`): canceladas fora de «Encomendas do mês», cada número com o mês passado até ao mesmo dia, cor só no que precisa de atenção, cartões a ocupar a largura, gráfico sem o dia de hoje enquanto não houver encomendas, cartão do investimento mais curto, erro com «Tentar outra vez». Contas em `dashboard/domain/month_summary.dart`. Gráfico novo (2026-11-29, publicado na web, versão d09baf10; web anterior em `~/apps/backoffice-web-old-20261129-c`): `dashboard/presentation/sales_chart.dart`, 7/14/30 dias, totais com o período anterior, linhas animadas com área em degradê, caixa ao tocar.
- Cores (2026-11-29): todas em `AppColors` (`app/theme.dart`), com nomes (danger, success, warning, textMuted, status…); nada de `Color(0x…)` solto nos ecrãs (só `core/colors.dart`, para as cores que vêm dos dados). O `test/app/theme_contrast_test.dart` obriga o texto a ter contraste ≥ 4,5:1.
- Design system «Oficina da marca» (2026-11-29, publicado na web, versão 207adb22; web anterior em `~/apps/backoffice-web-old-20261129-e`; spec `docs/superpowers/specs/2026-11-29-design-system-oficina-design.md`): creme `background`, tinta `ink`, dourado do filamento `gold` **só como preenchimento** (texto por cima sempre `ink`; o dourado legível é `goldText`); Poppins nos títulos, Manrope no resto. Cantos em `AppRadius`, espaçamentos em `AppSpacing`. O `test/app/design_tokens_test.dart` falha se um ecrã usar `Color(0x…)` ou `BorderRadius.circular(<número>)`. Windows e APK com estas cores desde a v0.3.3.
- Dashboard v2 (2026-11-29, publicado na web, versão f986b097; web anterior em `~/apps/backoffice-web-old-20261129-f`; esboço `docs/ecras/dashboard-v2-esboco.md`): KPIs com tendência e ícone, atividade recente (só das encomendas: nova/atualizada e estado, não o que mudou), vendas por canal (donut, ≤ 4 fatias) e produtos mais vendidos (barras). Contas em `dashboard/domain/dashboard_insights.dart`; componentes em `dashboard/presentation/widgets/`. Nos widgets do Dashboard, cores **só** de `colorScheme` e de `AppStatusColors.of(context)` (extensão do tema com sucesso e aviso), nunca `AppColors`. Cartões lado a lado com a mesma altura (2026-11-29, publicado na web, versão 0fedaf74; web anterior em `~/apps/backoffice-web-old-20261129-g`): `widgets/equal_height_row.dart`, em duas passagens, com a altura do mais alto como **mínimo** (não usar `IntrinsicHeight`: o gráfico e o donut têm LayoutBuilder; uma altura apertada fazia o cartão do investimento transbordar quando os dados chegavam).
- Morada de envio e «Deve ter acabado» (2026-11-29, publicado na API e na web, versão 1ae68fae; cópias `api/routes/orders.php.bak-20261129`, `api/routes/customers.php.bak-20261129` e `~/apps/backoffice-web-old-20261129-h`): `GET /api/orders` devolve `address_id` (a morada que a Etsy mandou); o detalhe da encomenda mostra-a no cartão Cliente, com Copiar (`orders/domain/order_address.dart`; sem morada não se usa outra do cliente). Gravar um cliente atualiza as moradas no sítio (o id fica): antes apagava e criava de novo, e a encomenda perdia a morada sem erro. Prova: `php tests/customer-address-http-check.php` (com a API a correr). O Rui confirmou a 2026-12-01 que uma encomenda verdadeira da Etsy mostra a morada. Produção: passado o tempo estimado a tarefa NÃO muda de coluna sozinha (a app não sabe se a impressora acabou); o cartão diz «Deve ter acabado» e o topo tem «Passar a pós-processamento» (`PrintJob.shouldBeDoneAt`). Windows e APK com isto desde a v0.3.3.
- KPIs clicáveis (2026-11-29, publicado na web, versão 470f6ca4; web anterior em `~/apps/backoffice-web-old-20261129-i`): tocar num KPI abre a lista por trás do número. Vendas, lucro, encomendas, valor médio e lucro depois dos fixos → Encomendas com «Este mês»; Por fazer e Atrasadas → os filtros com esses nomes; Custos fixos → `/costs?tab=fixos`. Os filtros (`orders/domain/order_quick_filter.dart`) usam a MESMA regra do cartão, aparecem como etiqueta com ✕ e os separadores de estado contam só o que o filtro deixa ver. «Por fazer» conta encomendas (pendentes e em produção), por isso abre as Encomendas e não a Produção.
- API (2026-11-29, publicada; cópia `api/src/supplier_purchases.php.bak-20261129-b`): um PUT de compra sem o campo `discount` mantém o desconto gravado (as apps v0.3.2 não o mandam).
- Acessibilidade (2026-11-29, publicada na web, versão 38e6705a; web anterior em `~/apps/backoffice-web-old-20261129-b`): botões só de ícone com `tooltip`; letra mínima 12; o `test/responsive_scan_test.dart` também corre com a letra a 200 % (telemóvel e portátil). Endereço que não existe → «Esta página não existe.» (`errorBuilder` do GoRouter, `test/app/unknown_route_test.dart`).
- Responsivo revisto (2026-12-02, publicado na web, versão 44aa6107; web anterior em `~/apps/backoffice-web-old-20261202`): no menu lateral, fora do modo demo, «Administrador» partia-se (conta numa linha, botões noutra; `test/app/app_shell_account_test.dart`, que corre FORA do modo demo, porque o varrimento em demo não tem o botão da palavra-passe); Encomendas em cartões quando a lista tem menos de 800 px (tablet ao alto escondia Pagamento, Prazo, Total e Lucro); menus e botões de escolha na Manrope (estilos que SUBSTITUEM os do tema precisam da família); Custos → Energia empilha campos abaixo de 340 px; Definições com a versão certa (`test/app/app_version_test.dart` obriga `appVersion` = pubspec; a v0.3.2 e a v0.3.3 mostram 0.3.1). Varrimento com 14 tamanhos (6 de tablet); as fontes verdadeiras dos testes estão em `test/support/real_fonts.dart`. O varrimento só apanha transbordos: textos partidos só se veem nas fotografias. Windows e APK com isto só numa v0.3.4.
- Canal Vinted (2026-12-02, publicado na base, na API e na web, versão b702d8a2; cópia da base antes: `~/backups-db/cubicodesign-manual-20261202-antes-018.sql.gz`; cópias `api/routes/orders.php.bak-20261202` e `~/apps/backoffice-web-old-20261202-b`; spec `docs/superpowers/specs/2026-12-02-canal-vinted-design.md`): migração 018 (canal `vinted`, manual, taxas a 0 até o Rui as confirmar em Custos → Taxas). O cliente paga o envio à Vinted e escolhe a transportadora: na criação da encomenda, com a origem Vinted, a entrega «Envio pela Vinted» (`delivery_method = other`, portes 0) vem já escolhida, com «Transportadora (opcional)» em `carrier_name`; noutro canal essa entrega não aparece. Prova: `php tests/vinted-order-http-check.php` (com a API a correr). Windows e APK com isto só numa v0.3.4.
- Envio CTT à vista (2026-12-02, publicado na web, versão a5d128e7; web anterior em `~/apps/backoffice-web-old-20261202-c`): o resumo de «Criar encomenda» mostra «Envio CTT (pagas tu)» numa linha própria. Porquê: a 1012 e a 1013 (vendas da Vinted) foram gravadas como Instagram com «Envio CTT» e portes cobrados a 0 €, e o custo dos CTT (5,40 € e 8,93 €) saiu do lucro sem se ver. Corrigidas à mão na base a 2026-12-02 (canal Vinted, `delivery_method = other`, portes pagos 0; nota no Histórico; cópia antes: `~/backups-db/cubicodesign-manual-20261202-antes-acerto-1012-1013.sql.gz`). Windows e APK só numa v0.3.5.
- Letras antes do 1.º ecrã e conta numa linha (2026-12-03, publicado na web, versão 18fe851b; web anterior em `~/apps/backoffice-web-old-20261203`): na web as letras do google_fonts chegam DEPOIS do primeiro desenho e os botões de escolha guardam a medida feita com a letra provisória («14 dias» e «30 dias» partiam-se no Dashboard desde o responsivo de 2026-12-02). O `main.dart` chama `preloadBrandFonts()` (`app/theme.dart`, espera até 3 s). Os testes NÃO apanham isto (as letras de teste estão no PC): confirmar na build da web. Menu lateral: nome, papel e botões de novo numa linha (decisão do Rui), botões com `VisualDensity.compact`; o `test/app/app_shell_account_test.dart` obriga-os a ficar na linha do nome. Windows e APK só numa v0.3.5.
- Gramas das cores fixas (2026-12-04, publicado na web, versão 463974d3; web anterior em `~/apps/backoffice-web-old-20261204`): o campo de gramas de cada cor da receita passou de 96 para 120 px; com 96 px «129,63» ficava cortado. Prova: `test/features/products/recipe_grams_width_test.dart` (com as letras verdadeiras, «1234,56» tem de caber no telemóvel e no PC). Windows e APK só numa v0.3.5.
- Registar gasto (2026-12-04, publicado na API e na web, versão 67f290ae; cópias `api/src/stock.php.bak-20261204`, `api/routes/stock.php.bak-20261204` e `~/apps/backoffice-web-old-20261204-b`): filamento gasto fora das encomendas (peça para casa, impressão falhada). `POST /api/filaments/{id}/waste` {grams, note} (só administrador) grava um movimento `failure` negativo; recusa gramas ≤ 0, nota vazia e mais do que o stock. Sem migração (o tipo já existia na 015). Botão «Registar gasto» no histórico do filamento; no histórico aparece «Gasto (fora das encomendas)». O desperdício do cartão «Investimento e retorno» sobe o mesmo, mas só aparece depois do acerto por pesagem de cada filamento. Provas: `php tests/stock-check.php`, `php tests/investment-check.php` e `php tests/stock-http-check.php` (com a API a correr). Windows e APK só numa v0.3.5.
- Custos das vendas da Vinted recalculados (2026-12-04, na base, aprovado pelo Rui; cópia antes: `~/backups-db/cubicodesign-manual-20261204-antes-custos-vinted.sql.gz`): o Rui corrigiu as gramas e os tempos de todos os produtos; as 7 linhas das encomendas 1012 a 1016 (Suporte F1, cores fixas) passaram de 23,44 € para 19,71 € de custo (fórmula de `variantUnitCost`, conferida contra o ecrã dos produtos). Nota «Custo recalculado (gramas e tempos corrigidos)» no Histórico de cada uma. Exceção consciente à «fotografia do custo do dia da venda»: os dados do produto estavam errados.
- Encomenda ↔ Produção (2026-12-10, publicado na web, versão 7dba653d; web anterior em `~/apps/backoffice-web-old-20261210`): a encomenda só tem «Em produção» para a produção toda e só passa sozinha a «Pronta» quando a última tarefa chega a «Concluído». Para o avanço se ver: cartão «Produção» no detalhe (cada tarefa e a coluna) e «1 de 2 concluídas» na lista (só Em produção; a linha da tabela cresce com `dataRowMaxHeight: double.infinity`). Avançar à mão para Pronta ou mais à frente com tarefas por concluir pergunta «Passar a Concluído» / «Só a encomenda» / «Cancelar» (`ProductionService.completeOpenJobs`). Detalhe em `docs/architecture.md`. Windows e APK só numa v0.3.5.
- Encomendas sem paginação (a API devolve todas): fica por decidir. O Dashboard, a Produção e o cartão do investimento fazem contas com a lista inteira; paginar só a lista partia esses números. Rever quando houver centenas de encomendas.
- Avisos de encomendas novas (Web Push, migração 013, 2026-11-24): só administradores, só na web; no iPhone/iPad só com o site no ecrã principal. Chaves VAPID no `.env`, criadas uma vez pelo `api/bin/vapid-setup.php` (nunca as mostra). A web tem um `web/flutter_bootstrap.js` próprio, sem o service worker do Flutter (apagava o `push_sw.js`). No PC, a API arranca com `OPENSSL_CONF=C:\php\extras\ssl\openssl.cnf` (chaves EC) e `php -d curl.cainfo="C:\Program Files\Git\mingw64\etc\ssl\certs\ca-bundle.crt"` (senão o envio dá cURL error 60). Provado no Chrome do PC e no iPhone do Rui (servidor) a 2026-11-24.
