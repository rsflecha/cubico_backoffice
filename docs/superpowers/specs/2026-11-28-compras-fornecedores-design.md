# Compras a fornecedores, investimento e retorno — desenho

Data: 2026-11-28 · Estado: para aprovação do Rui · Segue o passo 2 do stock
(`2026-11-26-stock-filamento-design.md`, publicado a 2026-11-27).

## 1. Porquê

Até hoje não se sabe **quanto já foi investido** na loja (filamento, embalagens, componentes,
impressora, ferramentas) nem **quanto disso as vendas já devolveram**. Também não se sabe **quanto
filamento se perdeu** em falhas, testes, protótipos e projetos que nunca foram registados.

O Rui quer registar cada compra que faz a um fornecedor (ex.: uma encomenda à Bambu com vários
filamentos e portes), incluindo as compras antigas, para o backoffice:

- somar o **valor investido**;
- comparar com as **vendas e o lucro** (que já existem);
- estimar o **desperdício**, mesmo sem registo do passado;
- e **encher o Stock sozinho**: um filamento comprado entra no Stock pela compra.

## 2. Objetivos, não-objetivos, anti-objetivos

**Objetivos**
- Registar uma compra a fornecedor com várias linhas, num só sítio, e não duas vezes.
- Cada linha de filamento cria o movimento de compra no Stock e atualiza o preço do filamento.
- Cartão no Dashboard com: investido (por tipo), vendas, lucro, % recuperado e desperdício (g e €).
- Poder lançar compras antigas com a data verdadeira.

**Não-objetivos (agora)**
- Desperdício separado por filamento ou por causa (fica para quando as falhas forem registadas, passo 3 do stock).
- Custo médio ou FIFO no custo das peças: o custo continua a ser o da última compra (decisão de 2026-11-27).
- Faturas, IVA, contabilidade, anexos de recibos.
- Ligar a linha «equipamento» à tabela `printers` (o €/h da impressora continua como está).

**Anti-objetivos (seria falhar mesmo a funcionar)**
- O mesmo filamento lançado duas vezes (como despesa e como compra no Stock) — números que deixam de bater.
- Um número com ar de certo e errado: o desperdício e o «recuperado» têm de dizer de onde vêm.
- O colaborador ver preços pagos ou o investimento.

## 3. Restrições

- As do projeto (`CLAUDE.md`): PHP 8.3 no servidor, `?` em todo o SQL, transações em escritas
  multi-tabela, interface PT-PT, modo demo a funcionar sem servidor, migração numerada (016) e
  `schema.sql` atualizado, no servidor só com aprovação e cópia da base antes.
- Os movimentos de stock **nunca se editam nem se apagam** (regra do passo 2): uma correção é um
  movimento novo (`reversal` existe para isso).
- O preço de `filaments.paid_price` é **por rolo**; os portes de `filaments.shipping_cost` são o total
  da compra e repartem-se por `spools_in_order` (`api/src/costs.php`).

## 4. Abordagens consideradas

- **A) Compra com cabeçalho e linhas, ligada ao Stock — escolhida pelo Rui.** Um registo só alimenta
  o investimento, o Stock e a conta do desperdício. É a mudança maior (tabelas e separador novos;
  o «Registar compra» do Stock muda de sítio).
- **B) Lista simples de despesas, à parte.** Rápida, mas obriga a lançar o filamento duas vezes e
  não dá o desperdício em gramas. Rejeitada.

## 5. O desenho

### 5.1 Onde fica

Novo separador em **Custos e preços**: «Compras a fornecedores» (não «Encomendas», para não
confundir com as dos clientes), entre «Embalagens e componentes» e «Portes de envio». Como todo o
Custos e preços, só para quem vê custos.

O botão **«Registar compra» sai do ecrã Stock**. O Stock fica com a lista, o histórico e «Acertar».

### 5.2 Uma compra

Cabeçalho: **fornecedor** (texto, com sugestões dos já usados), **data** (pode ser antiga),
**portes** (total pago de portes nessa compra, ≥ 0), **nota** opcional.

Linhas (uma ou mais), de três tipos:

| Tipo | Campos | Efeito |
|---|---|---|
| Filamento | filamento (da lista), rolos (1..255), preço por rolo (> 0) | movimento `purchase` no Stock (+ rolos × `spool_weight_g`) e atualiza `paid_price`, `shipping_cost`, `spools_in_order` do filamento |
| Embalagem ou componente | componente (da lista), packs, preço por pack (> 0) | soma `packs × units_per_pack` ao `stock_qty` do componente e atualiza o `pack_price` |
| Equipamento ou outro | descrição (texto), quantidade, preço unitário (> 0) | só conta no investimento |

**Total da compra** = Σ (quantidade × preço) + portes. É o que conta no investimento.

**Portes repartidos** pelas linhas na proporção do valor de cada linha (decisão do Claude, aceite
pelo Rui). No filamento, `filaments.shipping_cost` recebe a parte dos portes dessa linha e
`spools_in_order` os rolos dessa linha, para a conta de `costs.php` dar o custo por rolo com
os portes certos.

O «preço da última compra» de um filamento é o da compra com a **data mais recente** (não a última a
ser lançada): lançar uma compra antiga hoje não pode pôr o preço de 2025 no filamento.

### 5.3 Corrigir uma compra

Compras lançam-se à mão e vai haver enganos (sobretudo nas antigas). Pode editar-se e apagar-se uma
compra. Nas linhas de filamento, como os movimentos não se editam: ao mudar ou apagar uma linha, a
API grava um `reversal` do movimento antigo e, se a linha continuar, um `purchase` novo. O preço do
filamento volta a ser o da compra mais recente que sobra. Nos componentes, o `stock_qty` desfaz a
quantidade antiga e aplica a nova. Tudo numa transação.

### 5.4 O Stock

- Um filamento aparece no Stock quando tem **pelo menos um movimento** (compra ou acerto).
  Filamentos só da ficha (para orçamentar produtos ainda não comprados) não aparecem.
- Ordem do primeiro uso (explicar no ecrã vazio do Stock e nas notas da versão): **lançar primeiro
  as compras antigas, depois fazer o acerto na balança.** As compras antigas põem o stock «alto
  demais»; o acerto corrige-o para o real, e essa diferença é desperdício.

### 5.5 Investimento e retorno (Dashboard)

Cartão novo no Dashboard, só administrador, «desde o início»:

```
┌ Investimento e retorno ─────────────────── desde o início ┐
│ Investido        2 480,00 €   (filamento 610 · embalagens 95 ·  │
│                               equipamento 1 775)                 │
│ Vendas           1 930,00 €                                      │
│ Lucro              740,00 €   → recuperado 30 % do investido     │
│ Desperdício      1 900 g ≈ 28,00 €   (comprado − em stock − vendido) │
└──────────────────────────────────────────────────────────────────┘
```

- **Investido** = soma do total de todas as compras, partido por tipo de linha (os portes vão com a
  linha a que foram repartidos).
- **Vendas** e **lucro** = os mesmos números do Dashboard (encomendas canceladas contam 0), desde a
  primeira encomenda.
- **Lucro** aqui tira também os **custos fixos mensais** desde o início. Cada custo fixo ganha
  **mês de início** (obrigatório) e **mês de fim** (opcional, se foi cancelado) — decisão do Rui a
  2026-11-28. Conta: para cada custo, `monthly_value × meses pagos`, onde os meses pagos vão do
  mais tardio entre o seu início e o início do período até ao mais cedo entre o seu fim e o mês
  atual (inclusive). Os campos editam-se em Margens e custos fixos. Os custos que já existem ficam,
  na migração, com início no mês atual, e a app pede ao Rui que os corrija (aviso no separador até
  todos terem sido confirmados uma vez). Sem isto o «recuperado» ficava otimista.
- **Recuperado** = lucro ÷ investido (0 % se não houver investimento). 100 % = a loja pagou tudo.
- **Desperdício (g)** = gramas compradas (linhas de filamento) − gramas em stock agora − gramas
  vendidas. **Gramas vendidas** = Σ, nas encomendas não canceladas, quantidade × gramas por peça da
  variante (a receita **atual**: se a receita mudou, as vendas antigas contam a nova — mostrar este
  aviso em letra pequena).
- **Desperdício (€)** = gramas de desperdício × preço médio por grama do filamento comprado
  (Σ valor das linhas de filamento com os seus portes ÷ Σ gramas compradas).
- Se o desperdício der **negativo** (vendeu-se mais do que se comprou, p.ex. compras antigas por
  lançar ou acerto por fazer), mostrar «—» e a frase «faltam compras ou o acerto», nunca um número
  negativo com ar de certo.

### 5.6 API (resumo)

- Tabelas novas `supplier_purchases` (cabeçalho) e `supplier_purchase_lines` (tipo, `filament_id`
  ou `component_id` ou descrição, quantidade, preço unitário, parte dos portes). O movimento de
  stock guarda de que linha veio (coluna nova em `filament_movements`).
- Rotas de compras só para administrador; o colaborador recebe 403. Um endpoint de resumo para o
  cartão do Dashboard, só administrador, com as contas feitas na API (como as outras contas oficiais).
- As rotas `POST /api/filaments/{id}/purchases` do passo 2 deixam de ser usadas pela app; a API passa
  a recusá-las ou a criar uma compra de uma linha — à escolha de quem constrói, desde que não haja
  dois caminhos a gravar compras de maneiras diferentes.

### 5.7 Modo demo

O demo tem duas ou três compras de exemplo (uma com filamento e embalagens, uma com equipamento),
para o cartão do Dashboard e o Stock mostrarem números.

### 5.8 Casos difíceis (decisões do Claude depois da leitura de um revisor)

- **Compras já gravadas pelo passo 2** (`POST /api/filaments/{id}/purchases`, publicado a
  2026-11-27): a migração 016 transforma cada movimento `purchase` sem compra a fornecedor numa
  compra de uma linha, com fornecedor «(sem fornecedor)» e a data do movimento. Assim entram no
  investimento e nada fica lançado duas vezes. Antes de correr no servidor, contar quantas são.
- **Data no Stock:** o movimento de uma compra fica com a **data da compra** (não a do dia em que foi
  lançada); o histórico ordena por essa data. O stock é uma soma, por isso a ordem não o muda.
- **Corrigir uma compra depois de um acerto:** é permitido, mas a app avisa «o stock deste filamento
  muda X g; se já pesaste depois desta compra, faz um acerto novo». Não se bloqueia: bloquear
  impedia corrigir enganos nas compras antigas.
- **Desperdício só com acerto feito:** sem consumo automático (passo 3), o stock só desce pelo
  acerto. Por isso o cartão só mostra o desperdício quando **todos os filamentos comprados** têm um
  acerto **depois** da sua última compra; senão mostra «—» e «falta acertar N filamentos». Filamentos
  vendidos mas nunca comprados contam nas gramas vendidas e são avisados («N filamentos vendidos sem
  compra lançada»).
- **Gramas vendidas** = todas as gramas da peça, vezes a quantidade: Σ `variant_filaments.grams`.
  A Cor 2 (`grams_color_2`) **já está lá dentro** (`api/src/costs.php` tira-a ao filamento
  principal); somá-la outra vez contava-a duas vezes. (Corrigido a 2026-11-28, ao escrever o plano.)
- **Início do período** = a data da compra a fornecedor mais antiga; calcula-se na hora (nada fica
  gravado), por isso lançar uma compra mais antiga recua o período sozinho.
- **Preço do filamento:** a compra mais recente por data, desempate pelo id mais alto. Se se apagar a
  única compra de um filamento, a ficha fica com os valores que tem (continua a servir para orçamentar).
- **Componentes:** apagar uma compra pode pôr o `stock_qty` negativo (as embalagens já se gastaram);
  deixa-se, com aviso, como no filamento.
- **Colaborador:** não regista compras (como já hoje: compras só para administrador).

## 6. Fica para quem constrói

- O aspeto dos ecrãs (lista de compras, formulário com linhas), seguindo os outros separadores.
- Os nomes exatos das tabelas, colunas e rotas.
- Se o fornecedor é texto livre com sugestões ou uma pequena tabela.
- O que fazer com as rotas de compra do passo 2 (ver 5.6).
