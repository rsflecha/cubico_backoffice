# Compras a fornecedores — decisões e pequenos pendentes

Recolhido do registo da obra (2026-11-28), antes de apagar o espaço de trabalho. Nada disto impede publicar (triagem da revisão final).

## Decisões tomadas pelo Claude
- Ruling: T1 também põe a rota antiga POST /api/filaments/{id}/purchases a responder 410 (mensagem do plano, T3) e adapta os casos de compra do stock-http-check.php para esperar 410; T3 só confirma — a API não pode ficar a chamar uma função apagada — custo se errado: uma linha mudada mais cedo.
- Ruling: T4 também tira o botão «Registar compra» do stock_screen.dart e apaga purchase_dialog.dart (e adapta os testes que o usam); T5 fica com o separador, o texto do ecrã vazio e os testes do Stock sem o botão — a app tem de compilar no fim de cada task — custo se errado: nenhum, só ordem.
- Ruling: o fixed-costs POST antigo a falhar entre T1 e T3 aceita-se (só na base do PC, nada publicado) — custo se errado: nenhum.
- Task 1: Ruling: mudar a data da compra conta como linha mudada para todas as linhas de filamento (reversal + purchase novo com a data nova); componentes e "other" não mexem — spec 5.8 (movimento com a data da compra) e 5.3/restrição (movimentos nunca se editam) — custo se errado: mais linhas no histórico ao corrigir uma data.
- Task 3: Ruling: RuntimeException de livro inconsistente (retirePurchaseLine) responde 409, não 404 — não é "compra inexistente" — custo se errado: código HTTP diferente num caso raro
- Task 3: Ruling: meses aceites como AAAA-MM ou AAAA-MM-DD, gravados no dia 1; outro formato 422 — o brief não fixava o formato de entrada — custo se errado: nenhum
- Task 3: Ruling: refreshFilamentPrice não repor o preço ao apagar a última compra está certo — spec 5.8 manda a ficha ficar com os valores — custo se errado: nenhum
- Task 4: Ruling: resumo do demo calculado (investido pelas compras demo, vendas/lucro pelas encomendas demo, custos fixos por meses); desperdício demo = exemplo fixo coerente — o demo não tem acertos — custo se errado: o demo mostra um desperdício inventado

## Pequenos pendentes (adiados)
- Task 1: minor (deferred): splitShipping última parte pode ficar negativa com valores minúsculos; clamp ≥ 0
- Task 1: minor (deferred): preço 0,004 passa a validação e grava 0,00; validar depois de arredondar
- Task 1: minor (deferred): SELECT CURDATE() repetido por linha
- Task 1: minor (deferred): stock-http-check «a rota antiga não gravou» procura "purchase" no histórico todo; falha numa base com compras; comparar contagens
- Task 1: minor (deferred): stockCreated/stockNumber possivelmente sem uso em routes/stock.php
- Task 1: minor (deferred): quantidades de componente/other até 65535 (não está no brief)
- Task 1: minor (deferred): sem teste a provar que componente/other não mexem quando só a data muda
- Task 2: minor (deferred): wasteFigures compara grams < 0 antes de arredondar (−1e-13 vira 'negative')
- Task 2: minor (deferred): stock_g inclui filamentos sem compras (plan-mandated); só o caminho 'negative' protege
- Task 2: minor (deferred): sem compras de filamento → 0 g ≈ 0 € com reason null (lê-se "sem desperdício" em vez de "sem dados")
- Task 2: minor (deferred): faltam testes: acerto mais antigo que a compra, linha apagada, delta de fixed_costs
- Task 2: minor (deferred): custos fixos contam desde a 1.ª compra mas vendas desde sempre (segue o spec)
- Task 2: minor (deferred): comparação created_at ao segundo
- Task 3: minor (deferred): stock-check/supplier-purchases-check apagam movimentos por filament_id e falham na FK se houver reversals desse filamento
- Task 3: minor (deferred): o 409 depende de um pedaço da mensagem; outro RuntimeException vira 404 enganador (classe de exceção própria)
- Task 3: minor (deferred): fixed-costs required: trim((string)) de array dá warning; «Falta preencher: monthly_value.» mostra nome inglês
- Task 3: minor (deferred): faltam testes: lines não-array → 422; colaborador 403 em /fixed-costs
- Task 3: minor (deferred): limpeza dos testes HTTP apaga id > max numa base partilhada (apanharia escritas da sync)
- Task 4: minor (deferred): testes do demo finos (investido após editar; custos fixos por meses com now fixo)
- Task 4: minor (deferred): demo addPurchase muda o preço do filamento e editar/apagar não o repõe (só demo)
- Task 4: minor (deferred): demo _seeded guarda um futuro falhado
- Task 4: minor (deferred): demo boughtG assume rolos de 1000 g
- Task 4: minor (deferred): supplierNamesProvider devolve [] enquanto carrega
- Task 5: minor (deferred): tryParse aceita NaN/Infinity nos preços e portes (exigir isFinite)
- Task 5: minor (deferred): _refresh() antes do mounted; invalidate com o diálogo fechado engolido por on StateError
- Task 5: minor (deferred): seletor de data com firstDate 2020 rebenta numa compra anterior
- Task 5: minor (deferred): faltam testes: linha mudada de filamento, troca de tipo, vírgula «20,5», tirar linha; título de teste «erro da API» errado
- Task 6: minor (deferred): sem investimento mostra «Recuperado 0,0 %» (número sem base; devia ser «—»)
- Task 6: minor (deferred): _parseMonth aceita anos 0000/1900; faltam testes de texto mau e mês 13
- Task 6: minor (deferred): custo por confirmar vem preenchido com o mês atual; Guardar sem olhar confirma uma data errada
- Task 6: minor (deferred): sem teste do «—» no Dashboard quando os custos fixos não carregam
- Final: minor (deferred): sold_g conta filamentos sem compra enquanto bought/stock não (aviso «vendidos sem compra» cobre em parte); minor (deferred): botão Voltar do Android ainda fecha a janela da compra a meio
