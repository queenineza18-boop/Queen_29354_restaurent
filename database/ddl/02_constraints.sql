-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV, Task 3 and Task 4 - unique rules, check rules, foreign keys
-- Run as queen_admin inside the PDB, after 01_create_tables.sql:
--         @02_constraints.sql
--
-- Every constraint in this file is named, enabled and validated. The rules were
-- chosen from what the 550 receipts actually contain, so a value that looks odd
-- (a payment of zero, a menu item priced at zero) is allowed on purpose and the
-- reason is written next to it.

SET SERVEROUTPUT ON
SET DEFINE OFF

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- ===========================================================================
-- UNIQUE rules - the business keys
-- ===========================================================================

-- The shop name is unique: two shops cannot trade under the same name.
ALTER TABLE outlet
  ADD CONSTRAINT uq_outlet_outlet_name UNIQUE (outlet_name);

-- One row per menu section; the board cannot list "Coffee" twice.
ALTER TABLE menu_category
  ADD CONSTRAINT uq_menu_category_category_name UNIQUE (category_name);

-- A product appears once per variant. That rule cannot be written here: the
-- variant is NULL for 56 of the 96 products, and Oracle treats every NULL as
-- different, so a plain UNIQUE (item_name, variant) would let the same drink
-- be inserted twice. It is a function-based unique index over NVL(variant,'-')
-- in 03_indexes.sql instead. See the dictionary, section 6.

-- Stock item names are unique: the storekeeper counts "Whole milk" once.
ALTER TABLE ingredient
  ADD CONSTRAINT uq_ingredient_ingredient_name UNIQUE (ingredient_name);

-- Two ways to pay cannot print the same name on the cash-up.
ALTER TABLE payment_method
  ADD CONSTRAINT uq_payment_method_method_name UNIQUE (method_name);

-- The receipt number printed on the paper is unique, and is the alternate key
-- a customer quotes when they come back with a complaint.
ALTER TABLE orders
  ADD CONSTRAINT uq_orders_order_no UNIQUE (order_no);

-- A receipt cannot have two line 1s.
ALTER TABLE order_line
  ADD CONSTRAINT uq_order_line_order_line_no UNIQUE (order_id, line_no);

-- The same offer cannot be applied twice to one receipt.
ALTER TABLE order_promotion
  ADD CONSTRAINT uq_order_promotion_order_promotion UNIQUE (order_id, promotion_id);

-- One promotion name, one promotion.
ALTER TABLE promotion
  ADD CONSTRAINT uq_promotion_promo_name UNIQUE (promo_name);

-- ===========================================================================
-- CHECK rules - the values the shop allows
-- ===========================================================================

-- Y/N flags. CHAR(1) rather than VARCHAR2(1) so every flag has the same width.
ALTER TABLE outlet
  ADD CONSTRAINT ck_outlet_is_active CHECK (is_active IN ('Y','N'));

ALTER TABLE staff
  ADD CONSTRAINT ck_staff_is_active CHECK (is_active IN ('Y','N'));

-- The three roles the till knows. Only MANAGER may authorise a discount
-- above 20 %, so the role has to be a closed list.
ALTER TABLE staff
  ADD CONSTRAINT ck_staff_role CHECK (role IN ('CASHIER','BARISTA','MANAGER'));

-- Nobody is hired in the future.
ALTER TABLE staff
  ADD CONSTRAINT ck_staff_hire_date CHECK (hire_date <= TRUNC(SYSDATE));

ALTER TABLE menu_item
  ADD CONSTRAINT ck_menu_item_is_active CHECK (is_active IN ('Y','N'));

-- A price cannot be negative. Zero is allowed because the two "Add on"
-- products are free extras; a CHECK > 0 would refuse real catalogue rows.
ALTER TABLE menu_item
  ADD CONSTRAINT ck_menu_item_unit_price CHECK (unit_price >= 0);

-- A price history row records a change, so the new price must differ from
-- the old one when there is an old one.
ALTER TABLE price_history
  ADD CONSTRAINT ck_price_history_new_price CHECK (new_price >= 0);

ALTER TABLE price_history
  ADD CONSTRAINT ck_price_history_change
  CHECK (old_price IS NULL OR old_price <> new_price);

-- Stock is counted in one of three units, and never goes below zero.
ALTER TABLE ingredient
  ADD CONSTRAINT ck_ingredient_unit CHECK (unit IN ('g','ml','pc'));

ALTER TABLE ingredient
  ADD CONSTRAINT ck_ingredient_qty_on_hand CHECK (qty_on_hand >= 0);

ALTER TABLE ingredient
  ADD CONSTRAINT ck_ingredient_reorder_level CHECK (reorder_level >= 0);

-- A recipe line has to consume something.
ALTER TABLE menu_item_ingredient
  ADD CONSTRAINT ck_menu_item_ingredient_qty CHECK (qty_per_unit > 0);

ALTER TABLE payment_method
  ADD CONSTRAINT ck_payment_method_is_cash CHECK (is_cash IN ('Y','N'));

-- The four states of a receipt.
ALTER TABLE orders
  ADD CONSTRAINT ck_orders_status
  CHECK (status IN ('OPEN','PAID','CLOSED','CANCELLED'));

ALTER TABLE orders
  ADD CONSTRAINT ck_orders_loyalty_used CHECK (loyalty_used IN ('Y','N'));

-- The bill adds up: net + 11 % tax = total. Rounded to the rupiah because the
-- till writes net and tax with three decimals and the total as whole money.
ALTER TABLE orders
  ADD CONSTRAINT ck_orders_amounts
  CHECK (ROUND(net_amount + tax_amount, 2) = total_amount);

-- No negative money anywhere on the header.
ALTER TABLE orders
  ADD CONSTRAINT ck_orders_net_amount CHECK (net_amount >= 0);

ALTER TABLE orders
  ADD CONSTRAINT ck_orders_tax_amount CHECK (tax_amount >= 0);

ALTER TABLE orders
  ADD CONSTRAINT ck_orders_total_amount CHECK (total_amount >= 0);

ALTER TABLE orders
  ADD CONSTRAINT ck_orders_amount_paid CHECK (amount_paid >= 0);

-- A line is a real quantity at a real price, and the printed total is the
-- arithmetic of the two.
ALTER TABLE order_line
  ADD CONSTRAINT ck_order_line_line_no CHECK (line_no > 0);

ALTER TABLE order_line
  ADD CONSTRAINT ck_order_line_quantity CHECK (quantity > 0);

ALTER TABLE order_line
  ADD CONSTRAINT ck_order_line_unit_price CHECK (unit_price >= 0);

ALTER TABLE order_line
  ADD CONSTRAINT ck_order_line_total
  CHECK (line_total = ROUND(quantity * unit_price, 2));

-- Money received: zero is allowed only because the sixteen loyalty receipts
-- were settled by a 100 % redemption and the till recorded no cash against
-- them. A CHECK > 0 would make the real extract unloadable.
ALTER TABLE payment
  ADD CONSTRAINT ck_payment_amount CHECK (amount >= 0);

ALTER TABLE payment
  ADD CONSTRAINT ck_payment_status CHECK (status IN ('SETTLED','VOID'));

-- Stock movements: the four kinds, a non-zero quantity, and a sign that
-- matches the kind (stock leaves on a sale or as waste, arrives on a purchase).
ALTER TABLE stock_movement
  ADD CONSTRAINT ck_stock_movement_type
  CHECK (movement_type IN ('SALE','PURCHASE','ADJUSTMENT','WASTE'));

ALTER TABLE stock_movement
  ADD CONSTRAINT ck_stock_movement_qty CHECK (qty <> 0);

ALTER TABLE stock_movement
  ADD CONSTRAINT ck_stock_movement_sign
  CHECK ( (movement_type = 'SALE'     AND qty < 0)
       OR (movement_type = 'PURCHASE' AND qty > 0)
       OR (movement_type IN ('ADJUSTMENT','WASTE')) );

-- A discount is a positive percentage, capped at 100.
ALTER TABLE promotion
  ADD CONSTRAINT ck_promotion_discount_pct
  CHECK (discount_pct > 0 AND discount_pct <= 100);

ALTER TABLE promotion
  ADD CONSTRAINT ck_promotion_valid_dates CHECK (valid_to >= valid_from);

ALTER TABLE order_promotion
  ADD CONSTRAINT ck_order_promotion_discount_pct
  CHECK (discount_pct > 0 AND discount_pct <= 100);

ALTER TABLE order_promotion
  ADD CONSTRAINT ck_order_promotion_discount_amount
  CHECK (discount_amount >= 0);

-- The audit log stores four kinds of action only.
ALTER TABLE audit_log
  ADD CONSTRAINT ck_audit_log_action
  CHECK (action IN ('INSERT','UPDATE','DELETE','REFUSED'));

-- ===========================================================================
-- FOREIGN KEYS - Task 4, the referential actions
-- ===========================================================================

-- Rule: NO ACTION. The shop is the root of every sale; a shop with staff or
-- receipts cannot be deleted, it is retired with is_active = 'N' instead.
ALTER TABLE staff
  ADD CONSTRAINT fk_staff_outlet FOREIGN KEY (outlet_code)
  REFERENCES outlet (outlet_code);

ALTER TABLE orders
  ADD CONSTRAINT fk_orders_outlet FOREIGN KEY (outlet_code)
  REFERENCES outlet (outlet_code);

-- Rule: ON DELETE SET NULL. Historical receipts name nobody, so a staff row can
-- be removed without the sale losing its money; the receipt simply becomes
-- "no cashier on record".
ALTER TABLE orders
  ADD CONSTRAINT fk_orders_staff FOREIGN KEY (staff_id)
  REFERENCES staff (staff_id) ON DELETE SET NULL;

-- Rule: NO ACTION. A section with products on it cannot disappear.
ALTER TABLE menu_item
  ADD CONSTRAINT fk_menu_item_category FOREIGN KEY (category_id)
  REFERENCES menu_category (category_id);

-- Rule: NO ACTION. Sales history outlives the menu: an item that sold cannot
-- be deleted, it is retired with is_active = 'N'.
ALTER TABLE order_line
  ADD CONSTRAINT fk_order_line_menu_item FOREIGN KEY (menu_item_id)
  REFERENCES menu_item (menu_item_id);

-- Rule: ON DELETE CASCADE. A recipe line means nothing without its product.
ALTER TABLE menu_item_ingredient
  ADD CONSTRAINT fk_menu_item_ingredient_item FOREIGN KEY (menu_item_id)
  REFERENCES menu_item (menu_item_id) ON DELETE CASCADE;

-- Rule: NO ACTION. An ingredient still used in a recipe cannot be deleted.
ALTER TABLE menu_item_ingredient
  ADD CONSTRAINT fk_menu_item_ingredient_ingredient FOREIGN KEY (ingredient_id)
  REFERENCES ingredient (ingredient_id);

-- Rule: NO ACTION. A stock movement must always name its ingredient.
ALTER TABLE stock_movement
  ADD CONSTRAINT fk_stock_movement_ingredient FOREIGN KEY (ingredient_id)
  REFERENCES ingredient (ingredient_id);

-- Rule: ON DELETE CASCADE. A line cannot exist without its receipt.
ALTER TABLE order_line
  ADD CONSTRAINT fk_order_line_order FOREIGN KEY (order_id)
  REFERENCES orders (order_id) ON DELETE CASCADE;

-- Rule: NO ACTION. Money received is financial history and is never cascaded
-- away with a receipt; the PL/SQL refuses to delete a paid receipt instead.
ALTER TABLE payment
  ADD CONSTRAINT fk_payment_order FOREIGN KEY (order_id)
  REFERENCES orders (order_id);

-- Rule: NO ACTION. A payment must use a method the shop has defined.
ALTER TABLE payment
  ADD CONSTRAINT fk_payment_method FOREIGN KEY (method_code)
  REFERENCES payment_method (method_code);

-- Rule: ON DELETE CASCADE. A discount row belongs to its receipt.
ALTER TABLE order_promotion
  ADD CONSTRAINT fk_order_promotion_order FOREIGN KEY (order_id)
  REFERENCES orders (order_id) ON DELETE CASCADE;

-- Rule: NO ACTION. An offer that has been used stays on record.
ALTER TABLE order_promotion
  ADD CONSTRAINT fk_order_promotion_promotion FOREIGN KEY (promotion_id)
  REFERENCES promotion (promotion_id);

-- Rule: ON DELETE SET NULL. A purchase, a stock count or waste has no receipt;
-- if a receipt is ever removed, the movement stays and forgets the order.
ALTER TABLE stock_movement
  ADD CONSTRAINT fk_stock_movement_order FOREIGN KEY (order_id)
  REFERENCES orders (order_id) ON DELETE SET NULL;

-- Rule: ON DELETE CASCADE. Price changes belong to the product.
ALTER TABLE price_history
  ADD CONSTRAINT fk_price_history_item FOREIGN KEY (menu_item_id)
  REFERENCES menu_item (menu_item_id) ON DELETE CASCADE;

-- ===========================================================================
-- Status of every constraint, which is also the screenshot for Task 3
-- ===========================================================================
COLUMN constraint_name FORMAT A34
COLUMN table_name      FORMAT A22
COLUMN constraint_type FORMAT A4
COLUMN status          FORMAT A9
COLUMN validated       FORMAT A9

SELECT constraint_name, constraint_type, table_name, status, validated
FROM   user_constraints
WHERE  constraint_type IN ('P','R','U','C')
ORDER  BY table_name, constraint_type, constraint_name;

-- Nothing may be left disabled or unvalidated.
SELECT COUNT(*) AS not_enabled
FROM   user_constraints
WHERE  status <> 'ENABLED' OR validated <> 'VALIDATED';
