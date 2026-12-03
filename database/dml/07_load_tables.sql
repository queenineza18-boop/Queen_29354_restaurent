-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV, Task 9 - move the cleaned rows into the tables
-- Run as queen_admin inside the PDB, after 06_clean.sql:
--         @07_load_tables.sql
--
-- Order of loading, parents first:
--   OUTLET, MENU_CATEGORY, PAYMENT_METHOD, INGREDIENT, PROMOTION
--   STAFF
--   MENU_ITEM, PRICE_HISTORY
--   MENU_ITEM_INGREDIENT
--   ORDERS
--   ORDER_LINE, PAYMENT, ORDER_PROMOTION
--
-- The 550 receipts and 638 lines come from the files. STAFF, INGREDIENT, the
-- recipes and the promotions cannot come from a receipt extract, so the rows
-- below are sample data and are labelled as such in the data dictionary; the
-- promotion they produce (the 16 loyalty receipts) is the Phase II decision.

SET SERVEROUTPUT ON
SET DEFINE OFF

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- ---------------------------------------------------------------------------
-- 1. OUTLET - the one shop in the extract
-- ---------------------------------------------------------------------------
INSERT INTO outlet (outlet_code, outlet_name, city, opening_date, is_active)
VALUES ('SHOP001', 'ROSTS Coffee Shop 001', 'Kigali', DATE '2023-02-06', 'Y');

-- ---------------------------------------------------------------------------
-- 2. MENU_CATEGORY - six sections, taken from the catalogue itself
-- ---------------------------------------------------------------------------
INSERT INTO menu_category (category_id, category_name)
SELECT 100 + ROW_NUMBER() OVER (ORDER BY category), category
FROM   (SELECT DISTINCT category FROM stg_product);

-- ---------------------------------------------------------------------------
-- 3. PAYMENT_METHOD - two in the file, one more so next month loads unedited
-- ---------------------------------------------------------------------------
INSERT INTO payment_method (method_code, method_name, is_cash) VALUES ('BCA',    'BCA transfer', 'N');
INSERT INTO payment_method (method_code, method_name, is_cash) VALUES ('CASH',   'Cash',         'Y');
INSERT INTO payment_method (method_code, method_name, is_cash) VALUES ('GOFOOD', 'GoFood',       'N');

-- ---------------------------------------------------------------------------
-- 4. INGREDIENT - the stock the kitchen counts (sample data)
-- ---------------------------------------------------------------------------
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (1,  'Arabica beans',     'g',  18000, 5000);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (2,  'Houseblend beans',  'g',  22000, 6000);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (3,  'Whole milk',        'ml', 40000, 12000);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (4,  'Skim milk',         'ml',  9000,  4000);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (5,  'Sugar',             'g',  15000,  3000);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (6,  'Simple syrup',      'ml',  6000,  2000);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (7,  'Palm sugar syrup',  'ml',  2500,  1000);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (8,  'Matcha powder',     'g',   1800,   600);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (9,  'Tea leaves',        'g',   3000,   800);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (10, 'Cocoa powder',      'g',   1200,   500);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (11, 'Ice cubes',         'g',  30000, 10000);
INSERT INTO ingredient (ingredient_id, ingredient_name, unit, qty_on_hand, reorder_level)
VALUES (12, 'Paper cup',         'pc',  1200,   300);

-- ---------------------------------------------------------------------------
-- 5. PROMOTION - the loyalty redemption Phase II decided on
--    A loyalty receipt printed 0, which the -20005 "above 20 % needs a manager"
--    rule would refuse if it were entered as a discount. It is a redemption,
--    not a discount: the reward was earned, so the percentage is 100.
-- ---------------------------------------------------------------------------
INSERT INTO promotion (promotion_id, promo_name, discount_pct, valid_from, valid_to)
VALUES (101, 'Loyalty redemption', 100, DATE '2025-01-01', DATE '2025-12-31');

-- ---------------------------------------------------------------------------
-- 6. STAFF - five people, sample data, all in the one shop
--    The staff_id values are explicit so the seed is repeatable; the identity
--    starts at 1001, so the next real employee does not collide with them.
-- ---------------------------------------------------------------------------
INSERT INTO staff (staff_id, outlet_code, full_name, role, hire_date, is_active) VALUES
  (1, 'SHOP001', 'Aline Uwase',    'MANAGER', DATE '2023-02-06', 'Y');
INSERT INTO staff (staff_id, outlet_code, full_name, role, hire_date, is_active) VALUES
  (2, 'SHOP001', 'Jean Bosco',     'BARISTA', DATE '2023-06-12', 'Y');
INSERT INTO staff (staff_id, outlet_code, full_name, role, hire_date, is_active) VALUES
  (3, 'SHOP001', 'Claudine Uwera', 'CASHIER', DATE '2024-01-08', 'Y');
INSERT INTO staff (staff_id, outlet_code, full_name, role, hire_date, is_active) VALUES
  (4, 'SHOP001', 'Eric Niyonsaba', 'BARISTA', DATE '2024-03-04', 'Y');
INSERT INTO staff (staff_id, outlet_code, full_name, role, hire_date, is_active) VALUES
  (5, 'SHOP001', 'Diane Mukamana', 'CASHIER', DATE '2024-09-16', 'Y');

-- ---------------------------------------------------------------------------
-- 7. MENU_ITEM - 96 products, keyed by the catalogue's own ProductId
--    Keeping the source id makes every later question ("which product is row
--    47?") answerable without a lookup.
-- ---------------------------------------------------------------------------
INSERT INTO menu_item (menu_item_id, category_id, item_name, variant, unit_price,
                       description, is_active)
SELECT p.product_id_num,
       c.category_id,
       p.product_name,
       p.variant,
       p.price_num,
       p.description,
       'Y'
FROM   stg_product p
JOIN   menu_category c ON c.category_name = p.category;

-- ---------------------------------------------------------------------------
-- 8. PRICE_HISTORY - the opening price of every product, one row each
--    old_price is NULL because there was no price before this one. changed_by
--    is the database user, which is the truth: the person who loaded the file
--    is the one who set the price.
-- ---------------------------------------------------------------------------
INSERT INTO price_history (menu_item_id, old_price, new_price, changed_by, changed_at)
SELECT menu_item_id, NULL, unit_price, USER, SYSTIMESTAMP
FROM   menu_item;

-- ---------------------------------------------------------------------------
-- 9. MENU_ITEM_INGREDIENT - a recipe per category (sample data)
--    The catalogue describes what each drink is, not how much of it the kitchen
--    uses, so these quantities are invented and labelled derived. One line per
--    ingredient per product is the composite primary key doing its job.
-- ---------------------------------------------------------------------------
INSERT INTO menu_item_ingredient (menu_item_id, ingredient_id, qty_per_unit)
WITH recipe (category_name, ingredient_id, qty) AS (
  SELECT 'Coffee',     2,  18 FROM dual UNION ALL   -- beans
  SELECT 'Coffee',     3, 150 FROM dual UNION ALL   -- milk
  SELECT 'Coffee',    11, 100 FROM dual UNION ALL   -- ice
  SELECT 'Coffee',    12,   1 FROM dual UNION ALL   -- cup
  SELECT 'Tea',        9,   5 FROM dual UNION ALL
  SELECT 'Tea',        3, 120 FROM dual UNION ALL
  SELECT 'Tea',       11, 100 FROM dual UNION ALL
  SELECT 'Tea',       12,   1 FROM dual UNION ALL
  SELECT 'Menu Gedhe', 1,  18 FROM dual UNION ALL
  SELECT 'Menu Gedhe', 3, 200 FROM dual UNION ALL
  SELECT 'Menu Gedhe', 7,  20 FROM dual UNION ALL
  SELECT 'Menu Gedhe',12,   1 FROM dual UNION ALL
  SELECT 'Snacks',     5,  20 FROM dual UNION ALL
  SELECT 'Other',     11, 200 FROM dual UNION ALL
  SELECT 'Add on',     6,  15 FROM dual UNION ALL
  SELECT 'Add on',     7,  15 FROM dual
)
SELECT mi.menu_item_id, r.ingredient_id, r.qty
FROM   menu_item mi
JOIN   menu_category mc ON mc.category_id = mi.category_id
JOIN   recipe r          ON r.category_name = mc.category_name;

-- ---------------------------------------------------------------------------
-- 10. ORDERS - 550 receipts
--     status CLOSED because every receipt in the file is paid and final; the
--     staff_id is NULL because the extract names nobody, which is exactly why
--     that column is nullable and why the FK is ON DELETE SET NULL.
-- ---------------------------------------------------------------------------
INSERT INTO orders (order_id, order_no, outlet_code, staff_id, ordered_at, status,
                    net_amount, tax_amount, total_amount, amount_paid, loyalty_used)
SELECT ROW_NUMBER() OVER (ORDER BY sale_ts, receipt_number),
       receipt_number,
       outlet,
       NULL,
       sale_ts,
       'CLOSED',
       net_num,
       tax_num,
       total_num,
       total_num,          -- the receipt was settled for the full printed total
       loyalty_flag
FROM   stg_receipt
WHERE  sale_ts IS NOT NULL;

-- ---------------------------------------------------------------------------
-- 11. ORDER_LINE - 638 lines, the Items cell split in 06_clean.sql
--     unit_price is copied from the menu, not from the file: the file has no
--     line price, only the receipt total. line_total is the arithmetic of
--     quantity and price, which the CHECK constraint verifies row by row.
-- ---------------------------------------------------------------------------
INSERT INTO order_line (order_line_id, order_id, menu_item_id, line_no,
                        quantity, unit_price, line_total)
SELECT ROW_NUMBER() OVER (ORDER BY o.order_id, l.line_no),
       o.order_id,
       i.product_id,
       l.line_no,
       1,
       mi.unit_price,
       mi.unit_price
FROM   stg_receipt_line l
JOIN   orders o        ON o.order_no = l.receipt_number
JOIN   stg_item_label i ON i.item_label = l.item_label AND i.matched = 'Y'
JOIN   menu_item mi    ON mi.menu_item_id = i.product_id;

-- ---------------------------------------------------------------------------
-- 12. PAYMENT - one payment per receipt
--     The 16 loyalty receipts carry 0: the till took no money because the
--     redemption covered the bill. That is why ck_payment_amount allows zero.
-- ---------------------------------------------------------------------------
INSERT INTO payment (payment_id, order_id, method_code, paid_at, amount, status)
SELECT ROW_NUMBER() OVER (ORDER BY o.order_id),
       o.order_id,
       r.method_code,
       o.ordered_at,
       o.total_amount,
       'SETTLED'
FROM   orders o
JOIN   stg_receipt r ON r.receipt_number = o.order_no;

-- ---------------------------------------------------------------------------
-- 13. ORDER_PROMOTION - the 16 loyalty receipts, at 100 %
--     discount_amount is the value of the lines, which is what the customer
--     would have paid. The receipt itself printed 0, so the header is untouched;
--     the history of what was given away lives here.
-- ---------------------------------------------------------------------------
INSERT INTO order_promotion (order_id, promotion_id, discount_pct, discount_amount)
SELECT o.order_id,
       101,
       100,
       NVL(SUM(ol.line_total), 0)
FROM   orders o
JOIN   order_line ol ON ol.order_id = o.order_id
WHERE  o.loyalty_used = 'Y'
GROUP  BY o.order_id;

COMMIT;

-- ---------------------------------------------------------------------------
-- 14. Row counts, which 10_validation.sql compares with staging
-- ---------------------------------------------------------------------------
COLUMN table_name FORMAT A22

SELECT 'OUTLET'             AS table_name, COUNT(*) AS rows_loaded FROM outlet
UNION ALL SELECT 'STAFF',              COUNT(*) FROM staff
UNION ALL SELECT 'MENU_CATEGORY',      COUNT(*) FROM menu_category
UNION ALL SELECT 'MENU_ITEM',          COUNT(*) FROM menu_item
UNION ALL SELECT 'PRICE_HISTORY',      COUNT(*) FROM price_history
UNION ALL SELECT 'INGREDIENT',         COUNT(*) FROM ingredient
UNION ALL SELECT 'MENU_ITEM_INGREDIENT', COUNT(*) FROM menu_item_ingredient
UNION ALL SELECT 'PAYMENT_METHOD',     COUNT(*) FROM payment_method
UNION ALL SELECT 'ORDERS',             COUNT(*) FROM orders
UNION ALL SELECT 'ORDER_LINE',         COUNT(*) FROM order_line
UNION ALL SELECT 'PAYMENT',            COUNT(*) FROM payment
UNION ALL SELECT 'STOCK_MOVEMENT',     COUNT(*) FROM stock_movement
UNION ALL SELECT 'PROMOTION',          COUNT(*) FROM promotion
UNION ALL SELECT 'ORDER_PROMOTION',    COUNT(*) FROM order_promotion
UNION ALL SELECT 'AUDIT_LOG',          COUNT(*) FROM audit_log
ORDER BY 1;
