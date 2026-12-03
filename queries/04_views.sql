-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV - test queries, the six views
-- Run as queen_admin inside the PDB after 07_load_tables.sql.
--
-- These are the queries to screenshot for Task 6: each view, its result, and
-- the two protected views refusing a write.

SET SERVEROUTPUT ON
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';

-- ---------------------------------------------------------------------------
-- vw_order_detail - the reporting view
-- ---------------------------------------------------------------------------
COLUMN order_no    FORMAT A22
COLUMN item_name   FORMAT A30
COLUMN cashier     FORMAT A18

SELECT order_no, ordered_at, outlet_name, cashier, category_name,
       item_name, variant, quantity, unit_price, line_total, payment_method
FROM   vw_order_detail
ORDER  BY ordered_at
FETCH FIRST 12 ROWS ONLY;

-- ---------------------------------------------------------------------------
-- vw_daily_sales - the summary view
-- ---------------------------------------------------------------------------
SELECT * FROM vw_daily_sales ORDER BY sales_day;

-- ---------------------------------------------------------------------------
-- vw_menu_sales - what sells
-- ---------------------------------------------------------------------------
SELECT * FROM vw_menu_sales
ORDER  BY line_revenue DESC NULLS LAST
FETCH FIRST 12 ROWS ONLY;

-- ---------------------------------------------------------------------------
-- vw_low_stock - what to reorder
-- ---------------------------------------------------------------------------
SELECT * FROM vw_low_stock ORDER BY shortfall DESC;

-- ---------------------------------------------------------------------------
-- vw_active_menu - WITH CHECK OPTION
--   1. Reading it works.
--   2. Updating a price works (the price clerk's job).
--   3. Setting is_active = 'N' through the view must fail with ORA-01402,
--      because the row would leave the view's own WHERE clause.
-- ---------------------------------------------------------------------------
SELECT * FROM vw_active_menu WHERE ROWNUM <= 5;

UPDATE vw_active_menu SET unit_price = unit_price WHERE ROWNUM = 1;

-- Uncomment the next line to show the refusal:
-- UPDATE vw_active_menu SET is_active = 'N' WHERE item_name = 'Air Mineral';

-- ---------------------------------------------------------------------------
-- vw_staff_directory - WITH READ ONLY
--   Writing through it must fail with ORA-42399.
-- ---------------------------------------------------------------------------
SELECT * FROM vw_staff_directory;

-- Uncomment the next line to show the refusal:
-- UPDATE vw_staff_directory SET role = 'MANAGER' WHERE staff_id = 1001;
