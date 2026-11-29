# Dashboard v2 — esboço (2026-11-29, por aprovar)

Referências: `docs/referencias/` (painel escuro com KPIs + área + atividade; painel de turismo com donut e barras).
Copia-se **a organização e o estilo dos componentes**, não as cores: tudo sai de
`Theme.of(context).colorScheme` (as cores do `ThemeData` atual, «Oficina da marca").

## Cores — só pelo tema

| Papel | De onde vem |
|---|---|
| Fundo da página / cartões | `scaffoldBackgroundColor` / `colorScheme.surface` + contorno `outlineVariant` |
| Texto / texto secundário | `onSurface` / `onSurfaceVariant` |
| Quadrado do ícone no KPI | `secondaryContainer` (dourado) com ícone `onSecondaryContainer` |
| Cartão em alerta (Atrasadas > 0) | `errorContainer` com texto `onErrorContainer` |
| Gráfico: Vendas / Lucro | `secondary` (linha) + `secondaryContainer` (área) / `primary` |
| Donut e barras (até 4 categorias) | `primary`, `secondaryContainer`, `secondary`, `outline` — sempre com % e nome escritos |
| Subiu / desceu (setas ↗ ↘) | **extensão do tema** `AppStatusColors` (success, warning), lida com `Theme.of(context).extension<AppStatusColors>()` |

O `ColorScheme` não tem «sucesso» nem «aviso». Para não haver cores fixas nos ecrãs, proponho uma
`ThemeExtension` no `theme.dart` com estas duas cores (os mesmos valores de hoje). Os widgets do
Dashboard não usam `AppColors` diretamente.

## Componentes (estilo das referências)

1. **KPI** — rótulo em cima à esquerda, valor grande em mono, linha pequena por baixo,
   tendência «↗ +12,5 % vs mês passado até hoje» (seta + texto, nunca só cor),
   quadrado do ícone 40×40 com canto `md` no canto superior direito.
2. **Gráfico de área** — o atual, com o cabeçalho da referência: título à esquerda,
   seletor 7/14/30 dias à direita, duas séries com área desvanecida, grelha muito leve.
3. **Donut «Vendas por canal»** — Etsy, Instagram, Facebook, Em mão (≤ 4 fatias).
   Centro: total do mês e «N encomendas». Legenda à direita (Windows) ou por baixo (iPhone),
   cada linha com o nome, a %, o valor. Uma frase de resumo por baixo («A Etsy fez 62 % das vendas»).
4. **Barras horizontais «Produtos mais vendidos»** — top 5 do mês, ordenadas, nome à esquerda,
   barra com canto `pill`, valor escrito no fim da barra (unidades · €).
5. **Atividade recente** — lista de 5–6: ícone redondo à esquerda (nova, paga, enviada…),
   título («Encomenda #1842 · Ana Martins»), linha pequena «há 2 h · 24,00 €»,
   etiqueta de estado à direita (a `StatusBadge` que já existe). «Ver todas» no fim.

Estados de cada cartão: a carregar (esqueleto com a forma final), vazio («Ainda sem vendas este mês»),
erro (traço + «Tentar outra vez»; nunca 0 €).

## Windows (≥ 900 px, com a barra lateral)

```
┌──────────────────────────────────────────────────────────────────────────────┐
│ Dashboard                                         [novembro 2026]  [⟳]       │
│ Como está a loja este mês                                                    │
├───────────────┬───────────────┬───────────────┬──────────────────────────────┤
│ Vendas    [€] │ Lucro     [↗] │ Encomendas [▤]│ Por fazer  [⎙]               │
│ 175,00 €      │ 118,08 €      │ 6             │ 3                            │
│ ↗ +12 % vs…   │ ↗ +8 % vs…    │ ↗ +2 vs…      │ 1 a imprimir                 │
├───────────────┼───────────────┼───────────────┼──────────────────────────────┤
│ Custos fixos  │ Lucro − fixos │ Valor médio*  │ Atrasadas [!]  (errorContainer)│
│ 26,92 €       │ 91,16 €       │ 29,17 €       │ 1                            │
└───────────────┴───────────────┴───────────────┴──────────────────────────────┘
┌────────────────────────────────────────────┬─────────────────────────────────┐
│ Vendas e lucro          [7d][14d][30d]     │ Atividade recente               │
│  ╱╲    ╱╲      ╱‾‾╲                         │ (↗) #1842 · Ana M.   [Pendente] │
│ ╱  ╲__╱  ╲____╱    ╲   (área)              │     há 2 h · 24,00 €            │
│ ● Vendas  ● Lucro                          │ (✓) #1841 paga       [Produção] │
│                                            │ …                  Ver todas →  │
└────────────────────────────────────────────┴─────────────────────────────────┘
┌──────────────────────────────┬───────────────────────────────────────────────┐
│ Vendas por canal             │ Produtos mais vendidos                        │
│   ◯ 175 €     ■ Etsy 62 %    │ Suporte auscultadores ███████████ 7 · 84 €    │
│  6 encom.     ■ Instagram 23%│ Árvore de Natal       ██████      4 · 48 €    │
│               ■ …            │ …                                             │
└──────────────────────────────┴───────────────────────────────────────────────┘
┌──────────────────────────────┬───────────────────────────────────────────────┐
│ Precisam de atenção          │ Investimento e retorno (só administrador)     │
└──────────────────────────────┴───────────────────────────────────────────────┘
```
`*` Valor médio por encomenda: número novo (Vendas ÷ encomendas não canceladas). Opcional.

Entre 600 e 900 px (iPad ao alto): KPIs em 2 colunas, o resto numa coluna.

## iPhone (< 600 px)

```
┌───────────────────────────┐
│ Dashboard            [⟳]  │
├─────────────┬─────────────┤
│ Vendas  [€] │ Lucro   [↗] │   KPIs em 2 colunas,
│ 175,00 €    │ 118,08 €    │   ícone 32×32, sem a linha
│ ↗ +12 %     │ ↗ +8 %      │   pequena (só a tendência)
├─────────────┼─────────────┤
│ Encomendas  │ Por fazer   │
│ Atrasadas ! │ …           │
├─────────────┴─────────────┤
│ Precisam de atenção       │   o que pede ação sobe
├───────────────────────────┤
│ Vendas e lucro            │
│ [7d][14d][30d]            │   seletor por baixo do título
│ (área, altura 200)        │
├───────────────────────────┤
│ Atividade recente (5)     │
├───────────────────────────┤
│ Vendas por canal          │
│      ◯ (160 px)           │   legenda por baixo
│ ■ Etsy 62 % · 108,50 €    │
├───────────────────────────┤
│ Produtos mais vendidos    │
├───────────────────────────┤
│ Investimento e retorno    │
└───────────────────────────┘
│ Início Encom. Prod. … Mais│   barra de baixo (já existe)
```

## Regras que ficam

- Colaborador: sem euros (Vendas, Lucro, Custos, Investimento escondidos), como hoje.
- Letra a 200 %: os KPIs passam a 1 coluna no iPhone em vez de cortar números.
- Toques ≥ 48 px; tooltip/caixa ao tocar no gráfico, nas fatias e nas barras.
- Animação só na entrada dos gráficos (como hoje) e respeitando «reduzir movimento».
- Widgets: um ficheiro por componente reutilizado (`kpi_card.dart`, `channel_donut.dart`,
  `top_products_bars.dart`, `recent_activity.dart`); contas em `dashboard/domain/` (testáveis sem ecrã).

## Decidido (Rui, 2026-11-29)

- **Atividade recente vem das encomendas que a app já tem** (sem mexer na API): as 5–6 com
  `updatedAt` mais recente; título «Encomenda #N · cliente», linha «há X · valor», etiqueta do estado
  atual. Mostra «nova» se `createdAt == updatedAt`, senão «atualizada». Não diz *o que* mudou
  (pagamento, envio…): isso só com o histórico (`order_events`), fica para depois se fizer falta.
  Contas em `dashboard/domain/recent_activity.dart`, testadas sem ecrã.
