-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV, Task 10 - validate the loaded data
-- Run as queen_admin inside the PDB after 07_load_tables.sql:
--         @10_validation.sql
--
-- Four questions, in the order the marker will ask them:
--   1. Do the row counts agree with the files, and if not, why?
--   2. Is any child row missing its parent?
--   3. Are all the constraints still enabled and validated?
--   4. Do joins, GROUP BY and subqueries return the numbers Phase II counted?

SET SERVEROUTPUT ON
SET DEFINE OFF

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- ===========================================================================
-- 1. Row counts: file vs staging vs table
-- ===========================================================================
COLUMN source FORMAT A28
COLUMN table_name FORMAT A22

SELECT 'receipts in the CSV files' AS source, COUNT(*) AS row_count FROM stg_receipt
UNION ALL SELECT 'receipts in ORDERS',        COUNT(*) FROM orders
UNION ALL SELECT 'lines split from Items',    COUNT(*) FROM stg_receipt_line
UNION ALL SELECT 'lines in ORDER_LINE',       COUNT(*) FROM order_line
UNION ALL SELECT 'products in the catalogue', COUNT(*) FROM stg_product
UNION ALL SELECT 'products in MENU_ITEM',     COUNT(*) FROM menu_item
UNION ALL SELECT 'payments (one per receipt)',COUNT(*) FROM payment
UNION ALL SELECT 'loyalty receipts flagged',  COUNT(*) FROM orders WHERE loyalty_used = 'Y'
UNION ALL SELECT 'loyalty promotions',        COUNT(*) FROM order_promotion;

-- The one number that needs explaining rather than matching: the sum of the
-- lines is priced from the catalogue, the header came from the till, and the 16
-- loyalty receipts were printed at 0. This query names the difference.
COLUMN explanation FORMAT A64

SELECT COUNT(*) AS receipts_whose_lines_differ_from_header
FROM   (SELECT o.order_id
        FROM   orders o
        JOIN   order_line ol ON ol.order_id = o.order_id
        GROUP  BY o.order_id, o.total_amount, o.loyalty_used
        HAVING SUM(ol.line_total) <> o.total_amount);

SELECT o.order_no, o.loyalty_used, o.total_amount, SUM(ol.line_total) AS line_sum
FROM   orders o
JOIN   order_line ol ON ol.order_id = o.order_id
GROUP  BY o.order_no, o.loyalty_used, o.total_amount
HAVING SUM(ol.line_total) <> o.total_amount
ORDER  BY o.order_no
FETCH FIRST 5 ROWS ONLY;

-- ===========================================================================
-- 2. Orphans: every child row must find its parent.
--    All four counts must be 0.
-- ===========================================================================
SELECT (SELECT COUNT(*) FROM order_line ol
        WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.order_id = ol.order_id))
         AS lines_without_order,
       (SELECT COUNT(*) FROM order_line ol
        WHERE NOT EXISTS (SELECT 1 FROM menu_item m WHERE m.menu_item_id = ol.menu_item_id))
         AS lines_without_item,
       (SELECT COUNT(*) FROM payment p
        WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.order_id = p.order_id))
         AS payments_without_order,
       (SELECT COUNT(*) FROM orders o
        WHERE NOT EXISTS (SELECT 1 FROM outlet ou WHERE ou.outlet_code = o.outlet_code))
         AS orders_without_outlet
FROM   dual;

-- ===========================================================================
-- 3. Every constraint still enabled and validated
-- ===========================================================================
SELECT COUNT(*) AS constraints_total,
       SUM(CASE WHEN status = 'ENABLED' AND validated = 'VALIDATED' THEN 1 ELSE 0 END)
         AS enabled_and_validated,
       SUM(CASE WHEN status <> 'ENABLED' OR validated <> 'VALIDATED' THEN 1 ELSE 0 END)
         AS problems
FROM   user_constraints
WHERE  constraint_type IN ('P','R','U','C')
AND    table_name NOT LIKE 'STG%'
AND    table_name NOT LIKE 'EXT%';

-- ===========================================================================
-- 4. The numbers from Phase II, recomputed from the tables
-- ===========================================================================
PROMPT --- the takings
SELECT COUNT(*)                  AS receipts,
       SUM(total_amount)         AS gross_sales,
       SUM(net_amount)           AS net_sales,
       SUM(tax_amount)           AS tax,
       ROUND(SUM(tax_amount) / SUM(net_amount) * 100, 2) AS tax_pct,
       ROUND(AVG(total_amount), 2) AS avg_receipt
FROM   orders;

PROMPT --- how the money came in
SELECT pm.method_name, COUNT(*) AS payments, SUM(p.amount) AS amount
FROM   payment p
JOIN   payment_method pm ON pm.method_code = p.method_code
GROUP  BY pm.method_name
ORDER  BY amount DESC;

PROMPT --- the busiest day
SELECT TRUNC(ordered_at) AS sales_day, COUNT(*) AS receipts, SUM(total_amount) AS gross
FROM   orders
GROUP  BY TRUNC(ordered_at)
ORDER  BY gross DESC;

PROMPT --- the five best sellers
SELECT mi.item_name, NVL(mi.variant,'-') AS variant,
       SUM(ol.quantity) AS units, SUM(ol.line_total) AS revenue
FROM   order_line ol
JOIN   menu_item mi ON mi.menu_item_id = ol.menu_item_id
GROUP  BY mi.item_name, mi.variant
ORDER  BY units DESC, revenue DESC
FETCH FIRST 5 ROWS ONLY;

PROMPT --- products that never sold (a subquery, not a join)
SELECT COUNT(*) AS products_never_sold
FROM   menu_item mi
WHERE  NOT EXISTS (SELECT 1 FROM order_line ol WHERE ol.menu_item_id = mi.menu_item_id);

PROMPT --- receipts with more than one line
SELECT COUNT(*) AS receipts_with_two_lines
FROM   (SELECT order_id FROM order_line GROUP BY order_id HAVING COUNT(*) > 1);

PROMPT --- what the loyalty redemption gave away
SELECT COUNT(*) AS redemptions, SUM(discount_amount) AS value_given
FROM   order_promotion
WHERE  promotion_id = 101;
