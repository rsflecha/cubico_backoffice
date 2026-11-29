# Desconto nas compras a fornecedores — desenho curto

Data: 2026-11-29 · Aprovado pelo Rui a 2026-11-29

## Porquê
Algumas compras tiveram desconto do vendedor. Hoje não há onde o escrever: o total da compra
fica acima do que se pagou.

## O que fica (decisão do Rui)
- **Um campo «Desconto» por compra**, em €, à parte, ao lado dos portes.
- **O desconto só mexe no valor final da compra:**
  `total = Σ quantidade × preço + portes − desconto`.
- **Não mexe em mais nada:** o preço por rolo que se escreve fica como está; o preço dos filamentos
  e dos componentes, o custo das peças e os movimentos do Stock não mudam.

## Regras
- Desconto ≥ 0 e não maior que `Σ quantidade × preço + portes` (o total nunca fica negativo).
  Senão, 422 com mensagem em português.
- Só o administrador vê e grava (como o resto das compras). Valores do utilizador sempre por `?`.

## Base de dados — migração 017
- `supplier_purchases.discount DECIMAL(10,2) NOT NULL DEFAULT 0`. Compras já gravadas ficam com 0.
- Atualizar `schema.sql`. No servidor: cópia da base antes
  (`~/backups-db/cubicodesign-manual-20261129-antes-017.sql.gz`).

## API
- `cleanSupplierPurchase` valida `discount`; criar e editar gravam-no; `supplierPurchaseOut`
  devolve `discount` e o `total` já com o desconto.

## App
- Modelo `SupplierPurchase` com `discount`; formulário com o campo «Desconto» ao lado de «Portes»
  (`decimalField()`/`parseDecimal()`); o total da janela e da lista já com o desconto
  (e «desconto −X €» onde se mostram os portes). Repositório demo igual.

## Investimento e retorno (decisão do Rui: tira o desconto)
- O total investido passa a ser `Σ linhas + portes − Σ descontos` (o que saiu do bolso).
- As parcelas por tipo (filamento, componentes, outros) ficam pelo preço das linhas; o desconto
  aparece como parcela própria («descontos −X €»), para a soma bater certo sem mexer nos tipos.

## Abordagens consideradas
- **Campo à parte, só no total (escolhida pelo Rui).**
- Repartir o desconto pelas linhas e baixar o preço dos rolos — recusada pelo Rui: o preço por rolo é para manter.
- Desconto como portes negativos — falseia os portes. Recusada.

## Provas
- `php tests/supplier-purchases-check.php`: total com desconto; preço do filamento e movimento do Stock
  iguais com e sem desconto; desconto maior que o total → 422.
- `php tests/supplier-purchases-http-check.php`: a rota aceita e devolve `discount`.
- `flutter analyze` limpo e `flutter test` a passar (total do formulário com desconto).
