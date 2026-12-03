-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV - test queries, GROUP BY
-- Run as queen_admin inside the PDB after 07_load_tables.sql.

SET SERVEROUTPUT ON
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';

-- ---------------------------------------------------------------------------
-- 1. Takings per day
-- ---------------------------------------------------------------------------
SELECT TRUNC(o.ordered_at) AS sales_day,
       COUNT(DISTINCT o.order_id) AS receipts,
       SUM(ol.quantity) AS items,
       SUM(o.total_amount) AS gross
FROM   orders o
JOIN   order_line ol ON ol.order_id = o.order_id
GROUP  BY TRUNC(o.ordered_at)
ORDER  BY sales_day;

-- ---------------------------------------------------------------------------
-- 2. Takings per menu section
-- ---------------------------------------------------------------------------
COLUMN category_name FORMAT A16

SELECT mc.category_name,
       COUNT(DISTINCT ol.order_id) AS receipts,
       SUM(ol.quantity) AS units,
       SUM(ol.line_total) AS revenue,
       ROUND(AVG(ol.unit_price), 2) AS avg_price
FROM   order_line ol
JOIN   menu_item mi     ON mi.menu_item_id = ol.menu_item_id
JOIN   menu_category mc ON mc.category_id = mi.category_id
GROUP  BY mc.category_name
ORDER  BY revenue DESC;

-- ---------------------------------------------------------------------------
-- 3. The cash-up: how much money came in, by method
-- ---------------------------------------------------------------------------
SELECT pm.method_name, pm.is_cash,
       COUNT(*) AS payments,
       SUM(p.amount) AS amount,
       ROUND(AVG(p.amount), 2) AS avg_ticket
FROM   payment p
JOIN   payment_method pm ON pm.method_code = p.method_code
GROUP  BY pm.method_name, pm.is_cash
ORDER  BY amount DESC;

-- ---------------------------------------------------------------------------
-- 4. Busiest hour of the day
-- ---------------------------------------------------------------------------
SELECT TO_CHAR(ordered_at, 'HH24') AS hour_of_day,
       COUNT(*) AS receipts,
       SUM(total_amount) AS gross
FROM   orders
GROUP  BY TO_CHAR(ordered_at, 'HH24')
ORDER  BY receipts DESC
FETCH FIRST 6 ROWS ONLY;

-- ---------------------------------------------------------------------------
-- 5. Products that sold in more than one receipt, with a HAVING clause
-- ---------------------------------------------------------------------------
SELECT mi.item_name, COUNT(DISTINCT ol.order_id) AS receipts, SUM(ol.quantity) AS units
FROM   order_line ol
JOIN   menu_item mi ON mi.menu_item_id = ol.menu_item_id
GROUP  BY mi.item_name
HAVING COUNT(DISTINCT ol.order_id) > 5
ORDER  BY receipts DESC
FETCH FIRST 10 ROWS ONLY;
