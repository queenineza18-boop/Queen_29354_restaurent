-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV, Task 4 - demonstrate CASCADE, SET NULL and NO ACTION
-- Run as queen_admin inside the PDB after the data is loaded:
--         @09_cascade_tests.sql
--
-- The script builds a throwaway slice of the shop (a test category, a test
-- product, a test shop, a test cashier and three test receipts), shows what
-- each delete rule does, then ROLLBACKs. Nothing that came from the receipts
-- is touched, and every query below prints the counts before and after so the
-- screenshots prove the effect.

SET SERVEROUTPUT ON
SET DEFINE OFF
WHENEVER SQLERROR CONTINUE

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- ===========================================================================
-- 0. Test data
-- ===========================================================================

-- A category and a product under it, to prove NO ACTION against a parent.
INSERT INTO menu_category (category_id, category_name) VALUES (999, 'ZZ Test Category');
INSERT INTO menu_item (menu_item_id, category_id, item_name, variant, unit_price)
VALUES (999, 999, 'ZZ Test Drink', NULL, 1000);

-- A shop and a cashier, to prove NO ACTION on the shop and SET NULL on the staff.
INSERT INTO outlet (outlet_code, outlet_name, city, is_active)
VALUES ('SHOPZZ', 'ZZ Test Shop', 'Kigali', 'Y');
INSERT INTO staff (staff_id, outlet_code, full_name, role, hire_date)
VALUES (9999, 'SHOPZZ', 'ZZ Test Cashier', 'CASHIER', DATE '2025-01-02');

-- Receipt A: has lines, a payment and a promotion. Used for CASCADE.
INSERT INTO orders (order_id, order_no, outlet_code, staff_id, ordered_at, status,
                    net_amount, tax_amount, total_amount, amount_paid, loyalty_used)
VALUES (999991, 'ZZTEST0001', 'SHOPZZ', 9999, TIMESTAMP '2025-01-02 10:00:00',
        'CLOSED', 900.901, 99.099, 1000, 1000, 'N');
INSERT INTO order_line (order_line_id, order_id, menu_item_id, line_no, quantity, unit_price, line_total)
VALUES (999991, 999991, 999, 1, 1, 1000, 1000);
INSERT INTO payment (payment_id, order_id, method_code, paid_at, amount, status)
VALUES (999991, 999991, 'CASH', TIMESTAMP '2025-01-02 10:00:00', 1000, 'SETTLED');

-- Receipt B: lines and a promotion but no payment. Used for CASCADE.
INSERT INTO orders (order_id, order_no, outlet_code, staff_id, ordered_at, status,
                    net_amount, tax_amount, total_amount, amount_paid, loyalty_used)
VALUES (999992, 'ZZTEST0002', 'SHOPZZ', 9999, TIMESTAMP '2025-01-02 11:00:00',
        'CLOSED', 0, 0, 0, 0, 'Y');
INSERT INTO order_line (order_line_id, order_id, menu_item_id, line_no, quantity, unit_price, line_total)
VALUES (999992, 999992, 999, 1, 1, 1000, 1000);
INSERT INTO order_promotion (order_promotion_id, order_id, promotion_id, discount_pct, discount_amount)
VALUES (999992, 999992, 101, 100, 1000);

-- Receipt C: belongs to the test cashier only, used for SET NULL.
INSERT INTO orders (order_id, order_no, outlet_code, staff_id, ordered_at, status,
                    net_amount, tax_amount, total_amount, amount_paid, loyalty_used)
VALUES (999993, 'ZZTEST0003', 'SHOPZZ', 9999, TIMESTAMP '2025-01-02 12:00:00',
        'CLOSED', 900.901, 99.099, 1000, 1000, 'N');
INSERT INTO order_line (order_line_id, order_id, menu_item_id, line_no, quantity, unit_price, line_total)
VALUES (999993, 999993, 999, 1, 1, 1000, 1000);

-- A stock movement tied to receipt A, to show SET NULL on a deleted order.
INSERT INTO stock_movement (movement_id, ingredient_id, order_id, movement_type, qty)
VALUES (999991, 1, 999991, 'SALE', -18);

COMMIT;

PROMPT ==========================================================
PROMPT Before any delete: what the test slice looks like
PROMPT ==========================================================
SELECT (SELECT COUNT(*) FROM order_line     WHERE order_id BETWEEN 999991 AND 999993) AS lines,
       (SELECT COUNT(*) FROM payment        WHERE order_id BETWEEN 999991 AND 999993) AS payments,
       (SELECT COUNT(*) FROM order_promotion WHERE order_id BETWEEN 999991 AND 999993) AS promos,
       (SELECT COUNT(*) FROM stock_movement WHERE order_id BETWEEN 999991 AND 999993) AS movements,
       (SELECT COUNT(*) FROM orders         WHERE staff_id = 9999)                    AS staff_orders
FROM   dual;

-- ===========================================================================
-- 1. NO ACTION - a receipt with money against it cannot be deleted
--    Expected: ORA-02292, child record found (fk_payment_order).
--    This is the rule that protects financial history: the payment is not
--    thrown away because someone deleted the header.
-- ===========================================================================
PROMPT ==========================================================
PROMPT 1. NO ACTION: delete receipt A while it has a payment (expect ORA-02292)
PROMPT ==========================================================
DELETE FROM orders WHERE order_id = 999991;

SELECT COUNT(*) AS receipt_a_still_there FROM orders WHERE order_id = 999991;

-- ===========================================================================
-- 2. ON DELETE CASCADE - receipt B goes, and its lines and promotion go with it
--    Receipt B has no payment, so nothing blocks the delete.
-- ===========================================================================
PROMPT ==========================================================
PROMPT 2. CASCADE: delete receipt B (its lines and promotion go too)
PROMPT ==========================================================
DELETE FROM orders WHERE order_id = 999992;

SELECT (SELECT COUNT(*) FROM orders          WHERE order_id = 999992) AS order_rows,
       (SELECT COUNT(*) FROM order_line      WHERE order_id = 999992) AS line_rows,
       (SELECT COUNT(*) FROM order_promotion WHERE order_id = 999992) AS promo_rows
FROM   dual;

-- ===========================================================================
-- 3. ON DELETE SET NULL - the cashier leaves, the receipts stay and forget him
-- ===========================================================================
PROMPT ==========================================================
PROMPT 3. SET NULL: delete the test cashier, receipts keep their money
PROMPT ==========================================================
DELETE FROM staff WHERE staff_id = 9999;

SELECT order_id, order_no, total_amount, staff_id
FROM   orders
WHERE  order_no IN ('ZZTEST0001','ZZTEST0003')
ORDER  BY order_no;

-- ===========================================================================
-- 4. ON DELETE SET NULL on a receipt - the stock movement outlives the order
--    Receipt A's payment has to go first, otherwise NO ACTION blocks the delete.
-- ===========================================================================
PROMPT ==========================================================
PROMPT 4. SET NULL on STOCK_MOVEMENT: remove the payment, then the receipt
PROMPT ==========================================================
DELETE FROM payment WHERE order_id = 999991;
DELETE FROM orders  WHERE order_id = 999991;

SELECT movement_id, ingredient_id, order_id, movement_type, qty
FROM   stock_movement
WHERE  movement_id = 999991;

-- ===========================================================================
-- 5. NO ACTION - the shop still has receipts, so it cannot be deleted
--    Expected: ORA-02292. A shop is retired with is_active = 'N', never deleted.
-- ===========================================================================
PROMPT ==========================================================
PROMPT 5. NO ACTION: delete a shop that still has receipts (expect ORA-02292)
PROMPT ==========================================================
DELETE FROM outlet WHERE outlet_code = 'SHOPZZ';

-- ===========================================================================
-- 6. NO ACTION - a category still has a product, so it cannot be deleted
--    Expected: ORA-02292.
-- ===========================================================================
PROMPT ==========================================================
PROMPT 6. NO ACTION: delete a category that still has a product (expect ORA-02292)
PROMPT ==========================================================
DELETE FROM menu_category WHERE category_id = 999;

-- ===========================================================================
-- 7. CASCADE on the menu side: deleting the product takes its recipe with it
-- ===========================================================================
PROMPT ==========================================================
PROMPT 7. CASCADE: a deleted product takes its recipe lines with it
PROMPT    (receipt C has to go first: NO ACTION protects its line)
PROMPT ==========================================================
DELETE FROM orders WHERE order_id = 999993;

INSERT INTO menu_item_ingredient (menu_item_id, ingredient_id, qty_per_unit)
VALUES (999, 1, 20);

SELECT COUNT(*) AS recipe_rows_before FROM menu_item_ingredient WHERE menu_item_id = 999;

DELETE FROM menu_item WHERE menu_item_id = 999;

SELECT COUNT(*) AS recipe_rows_after FROM menu_item_ingredient WHERE menu_item_id = 999;

-- ===========================================================================
-- 8. Clean up: put the schema back exactly as the load left it
-- ===========================================================================
PROMPT ==========================================================
PROMPT 8. ROLLBACK - the test rows disappear, the real data was never touched
PROMPT ==========================================================
ROLLBACK;

SELECT (SELECT COUNT(*) FROM orders)        AS orders,
       (SELECT COUNT(*) FROM order_line)    AS lines,
       (SELECT COUNT(*) FROM payment)       AS payments,
       (SELECT COUNT(*) FROM menu_item)     AS menu_items,
       (SELECT COUNT(*) FROM outlet)        AS outlets
FROM   dual;
