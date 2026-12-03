-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV - test queries, joins
-- Run as queen_admin inside the PDB after 07_load_tables.sql.
--
-- Five joins, each answering a question the owner actually asks. Every one of
-- them is also the reason an index exists in 03_indexes.sql.

SET SERVEROUTPUT ON
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';

-- ---------------------------------------------------------------------------
-- 1. One receipt, read the way the customer reads it
-- ---------------------------------------------------------------------------
COLUMN item_name FORMAT A32

SELECT o.order_no, o.ordered_at, mi.item_name, NVL(mi.variant,'-') AS variant,
       ol.quantity, ol.unit_price, ol.line_total, o.total_amount
FROM   orders o
JOIN   order_line ol ON ol.order_id = o.order_id
JOIN   menu_item mi  ON mi.menu_item_id = ol.menu_item_id
WHERE  o.order_no = 'SHOP001JAN2500001';

-- ---------------------------------------------------------------------------
-- 2. Menu items with their section and their current price
-- ---------------------------------------------------------------------------
SELECT mc.category_name, mi.item_name, NVL(mi.variant,'-') AS variant, mi.unit_price
FROM   menu_item mi
JOIN   menu_category mc ON mc.category_id = mi.category_id
ORDER  BY mc.category_name, mi.item_name
FETCH FIRST 15 ROWS ONLY;

-- ---------------------------------------------------------------------------
-- 3. Sales by cashier (left join: the historical receipts name no cashier)
-- ---------------------------------------------------------------------------
SELECT NVL(s.full_name,'(no cashier on record)') AS cashier,
       COUNT(*) AS receipts, SUM(o.total_amount) AS total_sales
FROM   orders o
LEFT   JOIN staff s ON s.staff_id = o.staff_id
GROUP  BY s.full_name
ORDER  BY total_sales DESC;

-- ---------------------------------------------------------------------------
-- 4. The recipe behind a product
-- ---------------------------------------------------------------------------
SELECT mi.item_name, i.ingredient_name, r.qty_per_unit, i.unit
FROM   menu_item mi
JOIN   menu_item_ingredient r ON r.menu_item_id = mi.menu_item_id
JOIN   ingredient i           ON i.ingredient_id = r.ingredient_id
WHERE  mi.item_name = 'Americano';

-- ---------------------------------------------------------------------------
-- 5. Payments with the method and the receipt they settle
-- ---------------------------------------------------------------------------
SELECT p.payment_id, o.order_no, pm.method_name, p.amount, p.status
FROM   payment p
JOIN   orders o          ON o.order_id = p.order_id
JOIN   payment_method pm ON pm.method_code = p.method_code
ORDER  BY p.amount DESC
FETCH FIRST 10 ROWS ONLY;
