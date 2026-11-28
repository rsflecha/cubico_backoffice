-- 016 — Compras a fornecedores.
--
-- Uma compra tem fornecedor, data, portes e linhas (filamento, componente/embalagem, outro:
-- equipamento, ferramentas...). As linhas de filamento alimentam o livro de movimentos do Stock
-- (filament_movements, migração 015); as de componente somam a components.stock_qty.
-- Os custos fixos passam a ter mês de início e de fim (start_month, end_month) e "datas confirmadas".
-- As compras de rolos do passo 2 (movimentos 'purchase' sem compra) convertem-se numa compra
-- «(sem fornecedor)» de uma linha cada.
--
-- Antes de correr no servidor: cópia da base (phpMyAdmin → Exportar), e
--   SHOW CREATE TABLE components;   (o id tem de ser SMALLINT UNSIGNED, senão a chave estrangeira falha)
--   SELECT COUNT(*) FROM filament_movements WHERE movement_type = 'purchase'
--      AND NOT EXISTS (SELECT 1 FROM filament_movements r WHERE r.reverses_id = filament_movements.id);
-- (só as compras que não foram anuladas por um reversal).
-- Depois de correr: SELECT COUNT(*) FROM supplier_purchases; tem de dar esse mesmo número.
--
-- Se falhar a meio: repor a cópia da base (não remendar à mão) e recomeçar.
-- Publicar a migração e a API nova seguidas, sem usar a app entre uma e outra.

CREATE TABLE supplier_purchases (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  supplier      VARCHAR(80) NOT NULL,
  purchase_date DATE NOT NULL,
  shipping_cost DECIMAL(10,2) NOT NULL DEFAULT 0,        -- portes da compra toda
  note          VARCHAR(255),
  user_id       INT UNSIGNED NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  legacy_movement_id INT UNSIGNED NULL,                  -- temporária, só para esta migração
  INDEX (purchase_date),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE supplier_purchase_lines (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  purchase_id    INT UNSIGNED NOT NULL,
  kind           ENUM('filament','component','other') NOT NULL,
  filament_id    SMALLINT UNSIGNED NULL,
  component_id   SMALLINT UNSIGNED NULL,
  description    VARCHAR(120),
  quantity       SMALLINT UNSIGNED NOT NULL,
  unit_price     DECIMAL(10,2) NOT NULL,                 -- por rolo / embalagem / unidade
  shipping_share DECIMAL(10,2) NOT NULL DEFAULT 0,       -- parte dos portes da compra (proporcional ao valor)
  grams          DECIMAL(10,2) NULL,                     -- filamento: quantidade × spool_weight_g do dia
  units_added    INT NULL,                               -- componente: quantidade × units_per_pack do dia
  FOREIGN KEY (purchase_id)  REFERENCES supplier_purchases(id) ON DELETE CASCADE,
  FOREIGN KEY (filament_id)  REFERENCES filaments(id),
  FOREIGN KEY (component_id) REFERENCES components(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

ALTER TABLE filament_movements
  ADD COLUMN supplier_purchase_line_id INT UNSIGNED NULL AFTER reverses_id,
  ADD FOREIGN KEY (supplier_purchase_line_id) REFERENCES supplier_purchase_lines(id) ON DELETE SET NULL;

ALTER TABLE fixed_costs
  ADD COLUMN start_month     DATE NULL,
  ADD COLUMN end_month       DATE NULL,
  ADD COLUMN dates_confirmed BOOLEAN NOT NULL DEFAULT FALSE;
UPDATE fixed_costs SET start_month = DATE_FORMAT(CURDATE(), '%Y-%m-01'), dates_confirmed = 0;
ALTER TABLE fixed_costs MODIFY start_month DATE NOT NULL;

-- Compras do passo 2 → compras «(sem fornecedor)» de uma linha.
INSERT INTO supplier_purchases (supplier, purchase_date, shipping_cost, user_id, legacy_movement_id)
SELECT '(sem fornecedor)', DATE(m.created_at), COALESCE(m.shipping_cost, 0), m.user_id, m.id
  FROM filament_movements m
 WHERE m.movement_type = 'purchase'
   AND m.supplier_purchase_line_id IS NULL
   AND NOT EXISTS (SELECT 1 FROM filament_movements r WHERE r.reverses_id = m.id);

INSERT INTO supplier_purchase_lines (purchase_id, kind, filament_id, quantity, unit_price, shipping_share, grams)
SELECT p.id, 'filament', m.filament_id, COALESCE(m.spools, 1), COALESCE(m.paid_price, 0),
       COALESCE(m.shipping_cost, 0), m.grams
  FROM supplier_purchases p
  JOIN filament_movements m ON m.id = p.legacy_movement_id;

UPDATE filament_movements m
  JOIN supplier_purchases p ON p.legacy_movement_id = m.id
  JOIN supplier_purchase_lines l ON l.purchase_id = p.id
   SET m.supplier_purchase_line_id = l.id;

ALTER TABLE supplier_purchases DROP COLUMN legacy_movement_id;
