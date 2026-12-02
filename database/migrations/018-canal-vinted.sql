-- 018 — Canal Vinted.
--
-- Mais um canal de vendas, à mão como o Instagram e o Facebook (não é automático).
-- Taxas a 0 até o Rui confirmar o que a Vinted cobra (editam-se em Custos e preços → Taxas).
-- O envio é pago pelo cliente à Vinted: na app, a entrega «Envio pela Vinted» usa o
-- delivery_method 'other' que já existe, com portes a 0.
--
-- Antes de correr no servidor: cópia da base (phpMyAdmin → Exportar).
-- Depois de correr: SELECT code, name, is_automatic FROM channels WHERE code = 'vinted'; → 1 linha, 0.
-- INSERT IGNORE: correr duas vezes não cria um segundo canal (o code é UNIQUE).

INSERT IGNORE INTO channels (code, name, transaction_fee, processing_fee, flat_fee, listing_fee, is_automatic)
VALUES ('vinted', 'Vinted', 0.00, 0.00, 0.00, 0.00, FALSE);
