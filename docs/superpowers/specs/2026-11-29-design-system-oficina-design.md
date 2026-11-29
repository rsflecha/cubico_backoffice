# Design system «Oficina da marca» — desenho

Data: 2026-11-29 · Ramo: `redesign-visual` · Aprovado pelo Rui a 2026-11-29 (pode alterar e publicar)

## Porquê
O laranja da app (`#C2410C`) foi sempre «provisório até haver cor oficial». A marca já tem identidade
noutros sítios: logotipo a preto e branco em Poppins, o dourado do filamento Bambu PLA Gold 10401
(`#E4BD68`) e o creme da loja Etsy (`#FAF8F5`). O Rui escolheu (opção A de 3, proposta com a skill
ui-ux-pro-max) pôr essa identidade no backoffice.

## Objetivos
- A app com as cores, as letras e o tom da loja e das peças.
- Cores, cantos e espaçamentos com **nome** (tokens) em `app/theme.dart`; nada de números soltos novos.
- Manter tudo o que já está provado: contraste ≥ 4,5:1 no texto, letra mínima 12, letra a 200 %.

## Fora de âmbito
- Modo escuro (fica para depois; os tokens deixam-no possível).
- Mudar a disposição dos ecrãs, a navegação ou o que cada ecrã mostra.
- Logotipo novo.

## Anti-objetivos (seria falhar, mesmo a funcionar)
- Dourado como texto ou como única pista de um estado sobre fundo claro (contraste 1,7:1).
- Ecrãs com metade do tema novo e metade do antigo publicados na web.

## Cores (`AppColors`)
| Nome | Hex | Para quê | Contraste conferido |
|---|---|---|---|
| `background` | `#FAF8F5` | fundo das páginas (creme) | — |
| `surface` | `#FFFFFF` | cartões, diálogos, campos | — |
| `surfaceMuted` | `#F3EFE8` | zonas secundárias, cabeçalhos de tabela | a conferir no teste |
| `border` | `#E7E2D9` | contorno dos cartões e divisórias | — |
| `ink` | `#1A1A1A` | texto principal, botão principal | 16,4 no creme |
| `onInk` | `#FAF8F5` | texto sobre `ink` | 16,4 |
| `textMuted` | `#5F5B54` | texto secundário | 6,4 creme · 6,8 branco |
| `gold` | `#E4BD68` | **só preenchimento**: seleção, destaques, indicador ativo; texto por cima sempre `ink` | `ink` sobre ouro 9,8 |
| `goldText` | `#8A6413` | dourado legível: nº da encomenda, ligações, linha «Vendas» do gráfico | 5,1 creme · 5,4 branco |
| `goldSurface` | `#F8EFD9` | fundo suave de um item selecionado | a conferir no teste |
| `sidebar` | `#111111` | barra lateral | — |
| `sidebarSelected` | `#2A2722` | item ativo da barra | — |
| `sidebarText` | `#A1A1AA` | texto da barra | a conferir (já passava em `#18181B`) |
| `sidebarAccent` | `#E4BD68` | indicador do item ativo e marca na barra | 10,6 |

Mantêm-se: `danger`, `success`, `successOnDark`, `warning`, `warningSurface`, `warningBorder` e as 6
cores de estado das encomendas (o teste volta a confirmar contra o creme e o branco).
Saem: `orange` e `orangeOnDark` (cada um dos 26 usos passa para `ink`, `goldText` ou `gold`, conforme o papel).

## Letras
- **Poppins 600** (a do logotipo): títulos de ecrã e de cartão (`headline*`, `titleLarge`, barra de cima).
- **Manrope**: o resto do texto (corpo, etiquetas, botões).
- **JetBrains Mono**: valores, nº de encomenda e SKU (como hoje).
- Mínimo 12; corpo 14–16.

## Cantos (`AppRadius`)
`sm` 6 (caixinhas, legendas) · `md` 8 (campos, botões) · `lg` 12 (cartões) · `xl` 16 (diálogos, folhas) · `pill` 999 (etiquetas).

## Espaçamentos (`AppSpacing`, escala de 4)
`xs` 4 · `sm` 8 · `md` 12 · `lg` 16 · `xl` 24 · `xxl` 32.
Página: 12 no telemóvel, 24 no ecrã grande (como hoje). Dentro dos cartões: 16. Densidade média.

## Componentes (no `ThemeData`, para os ecrãs herdarem)
- Cartões: brancos, contorno `border` de 1 px, sem sombra, canto `lg`.
- Botão principal: `ink` com texto `onInk`; secundário: contorno `ink`; de texto: `ink`; apagar: `danger`.
- Seleção (SegmentedButton, chips, item ativo): fundo `gold` com texto `ink`, mais um sinal que não é só cor (ícone ✓ ou letra mais forte).
- Campos: fundo branco, contorno `#78716C`, foco `ink` com 2 px (o dourado não chega a 3:1).
- Gráfico do Dashboard: Vendas em `goldText` com área `gold` desvanecida; Lucro em `success`.

## Abordagens consideradas
- **A · Oficina da marca (escolhida pelo Rui).**
- B · Painel escuro: segue a preferência geral por ecrãs escuros, mas obriga a rever todos os ecrãs.
- C · Estúdio laranja: mudança mínima, mas fica com a cor provisória.

## Fases (cada uma testada antes da seguinte)
1. Tokens e tema (`theme.dart`) + teste de contraste atualizado.
2. Barra lateral e barra de cima.
3. Os 26 usos do laranja, ecrã a ecrã.
4. Cantos e espaçamentos soltos passados aos tokens, ecrã a ecrã.
5. Ver tudo no browser (telemóvel e portátil); `flutter analyze`, `flutter test`.
6. Publicar só com aprovação, e só com as 5 fases feitas.

## Provas
- `test/app/theme_contrast_test.dart` com as cores novas (texto ≥ 4,5:1; contornos e indicadores ≥ 3:1).
- Um teste que falha se aparecer `Color(0x…)` ou `BorderRadius.circular(<número>)` fora de `theme.dart`/`core/colors.dart`.
- `test/responsive_scan_test.dart` (com letra a 200 %) continua a passar.
