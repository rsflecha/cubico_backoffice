-- 017 — Desconto nas compras a fornecedores.
--
-- Um desconto em € por compra, à parte. Só baixa o valor final da compra
-- (total = Σ quantidade × preço + portes − desconto) e o total investido do Dashboard.
-- Não mexe nos preços por rolo, na ficha dos filamentos, no custo das peças nem no Stock.
-- As compras já gravadas ficam com 0 (nada muda nelas).
--
-- Antes de correr no servidor: cópia da base (phpMyAdmin → Exportar).
-- Depois de correr: SELECT COUNT(*) FROM supplier_purchases WHERE discount <> 0; tem de dar 0.

ALTER TABLE supplier_purchases
  ADD COLUMN discount DECIMAL(10,2) NOT NULL DEFAULT 0 AFTER shipping_cost; -- desconto do vendedor na compra toda
