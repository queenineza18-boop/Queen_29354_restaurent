-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV, Task 5 - indexes
-- Run as queen_admin inside the PDB, after 02_constraints.sql:
--         @03_indexes.sql
--
-- Three groups:
--   A. one index on every foreign key column, so a parent delete and every
--      join can find the child rows without scanning the whole table;
--   B. indexes on the columns the reports filter and sort by;
--   C. the unique function-based index that enforces one row per product and
--      variant even when the variant is empty.
-- All of them are stored in the Phase III index tablespace rosts_idx.
--
-- Oracle does not index a foreign key for you. Without these, ON DELETE CASCADE
-- has to lock the whole child table, and the four reports in queries/ scan
-- ORDER_LINE (638 rows now, hundreds of thousands later).

SET SERVEROUTPUT ON
SET DEFINE OFF

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- ===========================================================================
-- A. Every foreign key column
-- ===========================================================================

-- Joins STAFF to its shop, and blocks a shop delete from scanning STAFF.
CREATE INDEX idx_staff_outlet_code
  ON staff (outlet_code) TABLESPACE rosts_idx;

-- The daily-sales report groups by shop; the FK needs it too.
CREATE INDEX idx_orders_outlet_code
  ON orders (outlet_code) TABLESPACE rosts_idx;

-- "Sales by cashier" and the SET NULL action on a deleted staff row.
CREATE INDEX idx_orders_staff_id
  ON orders (staff_id) TABLESPACE rosts_idx;

-- The menu screen lists products section by section.
CREATE INDEX idx_menu_item_category_id
  ON menu_item (category_id) TABLESPACE rosts_idx;

-- The best-seller report joins ORDER_LINE to MENU_ITEM on this column.
-- (ORDER_LINE.order_id is already the leading column of the unique constraint
-- uq_order_line_order_line_no, so it does not need a second index.)
CREATE INDEX idx_order_line_menu_item_id
  ON order_line (menu_item_id) TABLESPACE rosts_idx;

-- (MENU_ITEM_INGREDIENT.menu_item_id is the leading column of its primary key,
-- so only the ingredient side needs an index.)
CREATE INDEX idx_menu_item_ingredient_ingredient_id
  ON menu_item_ingredient (ingredient_id) TABLESPACE rosts_idx;

-- The stock report reads movements per ingredient, newest first.
CREATE INDEX idx_stock_movement_ingredient_id
  ON stock_movement (ingredient_id) TABLESPACE rosts_idx;

-- SET NULL on a deleted receipt, and the "stock used by this sale" query.
CREATE INDEX idx_stock_movement_order_id
  ON stock_movement (order_id) TABLESPACE rosts_idx;

-- Receipt -> payments, and the balance function that sums them.
CREATE INDEX idx_payment_order_id
  ON payment (order_id) TABLESPACE rosts_idx;

-- The cash-up report groups payments by method.
CREATE INDEX idx_payment_method_code
  ON payment (method_code) TABLESPACE rosts_idx;

-- (ORDER_PROMOTION.order_id is the leading column of
-- uq_order_promotion_order_promotion, so only the promotion side is indexed.)
CREATE INDEX idx_order_promotion_promotion_id
  ON order_promotion (promotion_id) TABLESPACE rosts_idx;

-- "What did this product cost before?" is a lookup by product.
CREATE INDEX idx_price_history_menu_item_id
  ON price_history (menu_item_id) TABLESPACE rosts_idx;

-- ===========================================================================
-- B. The columns the reports filter, join and sort by
-- ===========================================================================

-- Composite index: the daily-sales view filters one shop and a date range, and
-- sorts by time, so both columns belong in the same index, in that order.
CREATE INDEX idx_orders_outlet_ordered_at
  ON orders (outlet_code, ordered_at) TABLESPACE rosts_idx;

-- Composite index: the cash-up asks for one payment method over one day.
CREATE INDEX idx_payment_method_paid_at
  ON payment (method_code, paid_at) TABLESPACE rosts_idx;

-- Function-based index: the monthly report groups by TO_CHAR(ordered_at,'YYYY-MM'),
-- which a plain index on ordered_at cannot serve because the column is wrapped
-- in a function.
CREATE INDEX idx_orders_month
  ON orders (TO_CHAR(ordered_at,'YYYY-MM')) TABLESPACE rosts_idx;

-- ===========================================================================
-- C. The unique rule that a UNIQUE constraint cannot express
-- ===========================================================================
-- 56 of the 96 products have no variant, and NULL never equals NULL, so
-- UNIQUE (item_name, variant) would accept "Americano / NULL" twice. Replacing
-- the empty variant with a dash makes every product comparable, and the index
-- is unique, so the rule is enforced and the lookup is fast at the same time.
CREATE UNIQUE INDEX uq_menu_item_item_variant
  ON menu_item (item_name, NVL(variant,'-')) TABLESPACE rosts_idx;

-- ===========================================================================
-- Proof: every index, its tablespace and the column it covers
-- ===========================================================================
COLUMN index_name FORMAT A36
COLUMN table_name FORMAT A22
COLUMN tablespace_name FORMAT A12
COLUMN columns FORMAT A34

SELECT i.index_name, i.table_name, i.tablespace_name, i.uniqueness,
       LISTAGG(c.column_name, ', ') WITHIN GROUP (ORDER BY c.column_position) AS columns
FROM   user_indexes i
JOIN   user_ind_columns c ON c.index_name = i.index_name
WHERE  i.table_name NOT LIKE 'STG%'
GROUP  BY i.index_name, i.table_name, i.tablespace_name, i.uniqueness
ORDER  BY i.table_name, i.index_name;

-- A foreign key with no index of its own is the defect this script exists to
-- prevent. This query must return no rows.
SELECT c.table_name, c.constraint_name, cc.column_name
FROM   user_constraints c
JOIN   user_cons_columns cc ON cc.constraint_name = c.constraint_name
WHERE  c.constraint_type = 'R'
AND    NOT EXISTS (
         SELECT 1
         FROM   user_ind_columns ic
         WHERE  ic.table_name = c.table_name
         AND    ic.column_name = cc.column_name
         AND    ic.column_position = 1);
