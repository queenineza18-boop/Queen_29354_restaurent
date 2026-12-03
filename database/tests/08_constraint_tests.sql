-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV, Task 3 - prove every constraint type refuses bad data
-- Run as queen_admin inside the PDB after the data is loaded:
--         @08_constraint_tests.sql
--
-- Each block below is one statement that must FAIL, with the Oracle error the
-- marker should show. WHENEVER SQLERROR CONTINUE keeps the script running so
-- all of them can be captured in one screenshot; check the error numbers match
-- the comment above each statement.
--
-- ORA-00001  unique constraint violated          (PK and UNIQUE)
-- ORA-01400  cannot insert NULL                 (NOT NULL)
-- ORA-02290  check constraint violated           (CHECK)
-- ORA-02291  integrity constraint violated - parent key not found (FK)

SET SERVEROUTPUT ON
SET DEFINE OFF
WHENEVER SQLERROR CONTINUE

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

PROMPT ==========================================================
PROMPT 1. PRIMARY KEY - the same shop code twice  (expect ORA-00001)
PROMPT ==========================================================
INSERT INTO outlet (outlet_code, outlet_name, city, is_active)
VALUES ('SHOP001', 'A second shop with the same code', 'Kigali', 'Y');

PROMPT ==========================================================
PROMPT 2. FOREIGN KEY - a staff member in a shop that does not exist  (expect ORA-02291)
PROMPT ==========================================================
INSERT INTO staff (outlet_code, full_name, role, hire_date)
VALUES ('SHOP999', 'Ghost Employee', 'CASHIER', DATE '2025-01-01');

PROMPT ==========================================================
PROMPT 3. NOT NULL - a shop with no city  (expect ORA-01400)
PROMPT ==========================================================
INSERT INTO outlet (outlet_code, outlet_name, city, is_active)
VALUES ('SHOP777', 'Shop With No City', NULL, 'Y');

PROMPT ==========================================================
PROMPT 4. UNIQUE - two shops with the same trading name  (expect ORA-00001)
PROMPT ==========================================================
INSERT INTO outlet (outlet_code, outlet_name, city, is_active)
VALUES ('SHOP778', 'ROSTS Coffee Shop 001', 'Huye', 'Y');

PROMPT ==========================================================
PROMPT 5. CHECK - a negative price on the menu  (expect ORA-02290, ck_menu_item_unit_price)
PROMPT ==========================================================
INSERT INTO menu_item (category_id, item_name, variant, unit_price)
SELECT MIN(category_id), 'Impossible Latte', 'Test', -5000
FROM   menu_category;

PROMPT ==========================================================
PROMPT 6. CHECK - a receipt status the shop does not have  (expect ORA-02290, ck_orders_status)
PROMPT ==========================================================
INSERT INTO orders (order_no, outlet_code, ordered_at, status,
                    net_amount, tax_amount, total_amount)
VALUES ('SHOPTEST0000001', 'SHOP001', SYSTIMESTAMP, 'DONE', 9000, 990, 9990);

PROMPT ==========================================================
PROMPT 7. CHECK - a line whose total is not quantity x price  (expect ORA-02290, ck_order_line_total)
PROMPT ==========================================================
INSERT INTO order_line (order_id, menu_item_id, line_no, quantity, unit_price, line_total)
SELECT MIN(o.order_id), MIN(m.menu_item_id), 99, 1, 5000, 4000
FROM   orders o, menu_item m;

PROMPT ==========================================================
PROMPT 8. UNIQUE (function-based) - the same product and empty variant twice
PROMPT    (expect ORA-00001, uq_menu_item_item_variant)
PROMPT ==========================================================
INSERT INTO menu_item (category_id, item_name, variant, unit_price)
SELECT category_id, item_name, variant, unit_price
FROM   menu_item
WHERE  variant IS NULL AND ROWNUM = 1;

PROMPT ==========================================================
PROMPT 9. CHECK - a line with a zero quantity  (expect ORA-02290, ck_order_line_quantity)
PROMPT ==========================================================
INSERT INTO order_line (order_id, menu_item_id, line_no, quantity, unit_price, line_total)
SELECT MIN(o.order_id), MIN(m.menu_item_id), 98, 0, 5000, 0
FROM   orders o, menu_item m;

PROMPT ==========================================================
PROMPT 10. DEFAULT values fill themselves in
PROMPT     (this one must SUCCEED: qty_on_hand 0, reorder_level 0, is_active Y)
PROMPT ==========================================================
INSERT INTO outlet (outlet_code, outlet_name, city)
VALUES ('SHOP779', 'Default Test Shop', 'Musanze');

SELECT outlet_code, outlet_name, city, opening_date, is_active
FROM   outlet
WHERE  outlet_code = 'SHOP779';

ROLLBACK;

PROMPT ==========================================================
PROMPT 11. Constraints can be turned off and back on - and validated again
PROMPT ==========================================================
ALTER TABLE order_line DISABLE CONSTRAINT ck_order_line_quantity;

SELECT constraint_name, status, validated
FROM   user_constraints
WHERE  constraint_name = 'CK_ORDER_LINE_QUANTITY';

ALTER TABLE order_line ENABLE VALIDATE CONSTRAINT ck_order_line_quantity;

SELECT constraint_name, status, validated
FROM   user_constraints
WHERE  constraint_name = 'CK_ORDER_LINE_QUANTITY';

PROMPT ==========================================================
PROMPT 12. The full constraint list to screenshot
PROMPT ==========================================================
COLUMN constraint_name FORMAT A34
COLUMN table_name      FORMAT A22
COLUMN constraint_type FORMAT A3
COLUMN status          FORMAT A9
COLUMN validated       FORMAT A10

SELECT constraint_name, constraint_type, table_name, status, validated
FROM   user_constraints
WHERE  constraint_type IN ('P','R','U','C')
AND    table_name NOT LIKE 'STG%'
AND    table_name NOT LIKE 'EXT%'
ORDER  BY table_name, constraint_type, constraint_name;

-- Must be 0: every constraint enabled and validated.
SELECT COUNT(*) AS not_enabled_or_not_validated
FROM   user_constraints
WHERE  (status <> 'ENABLED' OR validated <> 'VALIDATED')
AND    table_name NOT LIKE 'STG%'
AND    table_name NOT LIKE 'EXT%';
