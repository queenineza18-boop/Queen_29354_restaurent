-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV, Task 6 - views
-- Run as queen_admin inside the PDB, after 03_indexes.sql:
--         @04_views.sql
--
-- Four views and two protected ones:
--   vw_order_detail     the reporting view: six tables joined into one readable row per line
--   vw_daily_sales      the summary view: GROUP BY day
--   vw_menu_sales       the summary view by product
--   vw_low_stock        the kitchen's reorder list
--   vw_active_menu      WITH CHECK OPTION, and the reason is below
--   vw_staff_directory  WITH READ ONLY, and the reason is below

SET SERVEROUTPUT ON
SET DEFINE OFF

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- ---------------------------------------------------------------------------
-- 1. Reporting view - one row per receipt line, with the names instead of keys
--    Used by the sales report and by the APEX order-history page, which both
--    need the same six joins; the view keeps that join in one place.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_order_detail AS
SELECT o.order_no,
       o.ordered_at,
       o.status,
       ou.outlet_name,
       s.full_name                       AS cashier,
       mc.category_name,
       mi.item_name,
       mi.variant,
       ol.line_no,
       ol.quantity,
       ol.unit_price,
       ol.line_total,
       o.total_amount,
       o.loyalty_used,
       (SELECT LISTAGG(pm.method_name, ' / ') WITHIN GROUP (ORDER BY pm.method_name)
          FROM payment p
          JOIN payment_method pm ON pm.method_code = p.method_code
         WHERE p.order_id = o.order_id)   AS payment_method
FROM   orders o
JOIN   outlet ou        ON ou.outlet_code = o.outlet_code
JOIN   order_line ol    ON ol.order_id = o.order_id
JOIN   menu_item mi     ON mi.menu_item_id = ol.menu_item_id
JOIN   menu_category mc ON mc.category_id = mi.category_id
LEFT   JOIN staff s     ON s.staff_id = o.staff_id;

-- ---------------------------------------------------------------------------
-- 2. Summary view - the day's takings
--    The number the owner asks for every evening: how many receipts, how many
--    items, and the money. One row per trading day.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_daily_sales AS
SELECT TRUNC(o.ordered_at)                       AS sales_day,
       o.outlet_code,
       COUNT(DISTINCT o.order_id)                AS receipts,
       SUM(ol.quantity)                          AS items_sold,
       SUM(o.net_amount)                         AS net_sales,
       SUM(o.tax_amount)                         AS tax,
       SUM(o.total_amount)                       AS gross_sales,
       ROUND(SUM(o.total_amount) / COUNT(DISTINCT o.order_id), 2) AS avg_receipt
FROM   orders o
JOIN   order_line ol ON ol.order_id = o.order_id
WHERE  o.status <> 'CANCELLED'
GROUP  BY TRUNC(o.ordered_at), o.outlet_code;

-- ---------------------------------------------------------------------------
-- 3. Summary view - what sells
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_menu_sales AS
SELECT mc.category_name,
       mi.item_name,
       NVL(mi.variant, '-')                      AS variant,
       COUNT(DISTINCT ol.order_id)               AS receipts,
       SUM(ol.quantity)                          AS units_sold,
       SUM(ol.line_total)                        AS line_revenue
FROM   menu_item mi
JOIN   menu_category mc ON mc.category_id = mi.category_id
LEFT   JOIN order_line ol ON ol.menu_item_id = mi.menu_item_id
GROUP  BY mc.category_name, mi.item_name, mi.variant;

-- ---------------------------------------------------------------------------
-- 4. Operational view - what to reorder before the next shift
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_low_stock AS
SELECT ingredient_name,
       unit,
       qty_on_hand,
       reorder_level,
       reorder_level - qty_on_hand AS shortfall
FROM   ingredient
WHERE  qty_on_hand <= reorder_level;

-- ---------------------------------------------------------------------------
-- 5. Protected view - the menu the cashier may edit
--    WITH CHECK OPTION, not WITH READ ONLY, because the price clerk does need
--    to update a price through this view. What must not happen is hiding a
--    product by setting is_active = 'N' through the very screen that only lists
--    active products: the row would vanish and the till would keep selling it.
--    The check option refuses that update instead of letting the row disappear.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_active_menu
AS SELECT menu_item_id, category_id, item_name, variant, unit_price, is_active
   FROM menu_item
   WHERE is_active = 'Y'
WITH CHECK OPTION CONSTRAINT ck_vw_active_menu;

-- ---------------------------------------------------------------------------
-- 6. Protected view - the staff list the order screen reads
--    WITH READ ONLY, because no screen has any business writing to STAFF: the
--    order screen only needs to show who is on shift, and a read-only view
--    removes the risk of a stray update through it. Payroll details are not in
--    the view at all, only what the till needs.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_staff_directory
AS SELECT s.staff_id, s.full_name, s.role, ou.outlet_name, s.is_active
   FROM staff s
   JOIN outlet ou ON ou.outlet_code = s.outlet_code
   WHERE s.is_active = 'Y'
WITH READ ONLY;

-- ---------------------------------------------------------------------------
-- Queries for the report - these are the results to screenshot
-- ---------------------------------------------------------------------------
COLUMN outlet_code FORMAT A8
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';

SELECT * FROM vw_daily_sales ORDER BY sales_day;

SELECT * FROM vw_order_detail
WHERE  ROWNUM <= 10
ORDER  BY ordered_at;

SELECT * FROM vw_menu_sales
ORDER  BY line_revenue DESC NULLS LAST
FETCH FIRST 10 ROWS ONLY;

SELECT * FROM vw_low_stock ORDER BY shortfall DESC;

SELECT * FROM vw_active_menu WHERE ROWNUM <= 5;

SELECT * FROM vw_staff_directory;

-- The check option in action: this update must fail with ORA-01402, because the
-- row would stop satisfying "WHERE is_active = 'Y'". Uncomment to demonstrate.
-- UPDATE vw_active_menu SET is_active = 'N' WHERE item_name = 'Americano';

-- The read-only view in action: this must fail with ORA-42399.
-- UPDATE vw_staff_directory SET role = 'MANAGER' WHERE staff_id = 1001;
