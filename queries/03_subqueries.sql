-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV - test queries, subqueries
-- Run as queen_admin inside the PDB after 07_load_tables.sql.

SET SERVEROUTPUT ON
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';

-- ---------------------------------------------------------------------------
-- 1. Products priced above the menu average (scalar subquery in WHERE)
-- ---------------------------------------------------------------------------
SELECT item_name, NVL(variant,'-') AS variant, unit_price
FROM   menu_item
WHERE  unit_price > (SELECT AVG(unit_price) FROM menu_item)
ORDER  BY unit_price DESC;

-- ---------------------------------------------------------------------------
-- 2. Receipts worth more than the day's average (correlated subquery)
-- ---------------------------------------------------------------------------
SELECT o.order_no, TRUNC(o.ordered_at) AS sales_day, o.total_amount
FROM   orders o
WHERE  o.total_amount > (
         SELECT AVG(x.total_amount)
         FROM   orders x
         WHERE  TRUNC(x.ordered_at) = TRUNC(o.ordered_at))
ORDER  BY o.total_amount DESC
FETCH FIRST 10 ROWS ONLY;

-- ---------------------------------------------------------------------------
-- 3. Products that never sold (NOT EXISTS)
-- ---------------------------------------------------------------------------
SELECT mi.item_name, NVL(mi.variant,'-') AS variant
FROM   menu_item mi
WHERE  NOT EXISTS (SELECT 1 FROM order_line ol WHERE ol.menu_item_id = mi.menu_item_id)
ORDER  BY mi.item_name;

-- ---------------------------------------------------------------------------
-- 4. The best-selling product in each section (inline view + ranking)
-- ---------------------------------------------------------------------------
COLUMN category_name FORMAT A16
COLUMN item_name     FORMAT A30

SELECT category_name, item_name, units
FROM   (SELECT mc.category_name, mi.item_name, SUM(ol.quantity) AS units,
               RANK() OVER (PARTITION BY mc.category_name ORDER BY SUM(ol.quantity) DESC) AS rnk
        FROM   order_line ol
        JOIN   menu_item mi     ON mi.menu_item_id = ol.menu_item_id
        JOIN   menu_category mc ON mc.category_id = mi.category_id
        GROUP  BY mc.category_name, mi.item_name)
WHERE  rnk = 1
ORDER  BY units DESC;

-- ---------------------------------------------------------------------------
-- 5. The one receipt with the highest bill, and everything on it
-- ---------------------------------------------------------------------------
SELECT o.order_no, o.ordered_at, o.total_amount, mi.item_name, ol.line_total
FROM   orders o
JOIN   order_line ol ON ol.order_id = o.order_id
JOIN   menu_item mi  ON mi.menu_item_id = ol.menu_item_id
WHERE  o.order_id = (SELECT order_id FROM orders ORDER BY total_amount DESC FETCH FIRST 1 ROW ONLY);
