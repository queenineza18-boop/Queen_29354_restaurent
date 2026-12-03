-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV, Task 5 - execution plan before and after the index
-- Run as queen_admin inside the PDB after 07_load_tables.sql:
--         @05_execution_plan.sql
--
-- One query, twice. The index is made INVISIBLE for the first plan and VISIBLE
-- for the second, so the comparison is honest without dropping and rebuilding
-- anything. Invisible means the optimiser ignores it while the index still
-- exists and is still maintained; that is exactly the "before the index" state.
--
-- The query: every line that sold one product. That is the join the best-seller
-- report runs, and ORDER_LINE.menu_item_id is the column the index is on.

SET SERVEROUTPUT ON
SET LINESIZE 160
SET PAGESIZE 100

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- Fresh statistics, otherwise the optimiser is guessing on 638 rows.
BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'ORDER_LINE', CASCADE => TRUE);
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'MENU_ITEM',  CASCADE => TRUE);
END;
/

-- ---------------------------------------------------------------------------
-- BEFORE: no usable index on the column
-- ---------------------------------------------------------------------------
ALTER INDEX idx_order_line_menu_item_id INVISIBLE;

EXPLAIN PLAN SET STATEMENT_ID = 'BEFORE' FOR
SELECT mi.item_name, SUM(ol.line_total) AS revenue
FROM   order_line ol
JOIN   menu_item mi ON mi.menu_item_id = ol.menu_item_id
WHERE  ol.menu_item_id = 1
GROUP  BY mi.item_name;

COLUMN plan_line FORMAT A110

SELECT plan_table_output AS plan_line
FROM   TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', 'BEFORE', 'BASIC +COST'));

-- Expect TABLE ACCESS FULL on ORDER_LINE.

-- ---------------------------------------------------------------------------
-- AFTER: the index is visible again
-- ---------------------------------------------------------------------------
ALTER INDEX idx_order_line_menu_item_id VISIBLE;

EXPLAIN PLAN SET STATEMENT_ID = 'AFTER' FOR
SELECT mi.item_name, SUM(ol.line_total) AS revenue
FROM   order_line ol
JOIN   menu_item mi ON mi.menu_item_id = ol.menu_item_id
WHERE  ol.menu_item_id = 1
GROUP  BY mi.item_name;

SELECT plan_table_output AS plan_line
FROM   TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', 'AFTER', 'BASIC +COST'));

-- Expect INDEX RANGE SCAN on IDX_ORDER_LINE_MENU_ITEM_ID, a lower cost and far
-- fewer consistent gets, which is the point of indexing every foreign key.

-- ---------------------------------------------------------------------------
-- The real thing: run the query and measure the work, not just the plan
-- ---------------------------------------------------------------------------
SET AUTOTRACE ON STATISTICS
SELECT mi.item_name, SUM(ol.line_total) AS revenue
FROM   order_line ol
JOIN   menu_item mi ON mi.menu_item_id = ol.menu_item_id
WHERE  ol.menu_item_id = 1
GROUP  BY mi.item_name;
SET AUTOTRACE OFF

-- Clean the plan table afterwards
DELETE FROM plan_table WHERE statement_id IN ('BEFORE','AFTER');
COMMIT;
