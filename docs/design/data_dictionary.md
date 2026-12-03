# Data dictionary — ROSTS logical schema (Phase II)

**Student:** Queen Ineza · **Student ID:** 29354
**Course:** INSY 8311 – Database Development with PL/SQL · **Instructor:** Eric Maniraguha
**Project:** Restaurant Order and Sales Tracking System (ROSTS)
**Companion files:** `normalization.md` (how these tables were derived), `erd.png` (the crow's-foot diagram)

---

## 0. How to read this document

**No data types and no sizes.** As Phase II asks, this is a logical design: it names the
entities, the columns, the keys and the relationships, and leaves `NUMBER(12,3)`, `VARCHAR2(60)`,
`DATE` and the rest to Phase IV, where they will be chosen against the real values.

**Required** means the column may not be empty (`NOT NULL`). **Unique** means no two rows may
share a value (a unique constraint), and a column marked *unique* and *required* is a candidate
key. A `PK` column is both by definition.

**Two kinds of unique constraint appear here.** A simple one on a single column (`order_no`,
`category_name`), and a composite one on two or more columns together (`order_id, line_no`).
Composites are marked where they apply.

**Column naming.** `_id` is a surrogate key, `_code` is a short business code, `_no` is a
document number a human reads out loud, `_at` is a moment in time, `_amount` is money,
`is_` is a yes/no flag. Foreign key columns carry the name of the key they point at, so
`ORDER_LINE.menu_item_id` is visibly the same thing as `MENU_ITEM.menu_item_id`.

**Three labels** appear in the "source" line of each table, and they are the same labels used in
`data/README.md` §6:

- **Real** — the rows come from the committed receipts and catalogue.
- **Derived** — the source cannot supply these rows, so they are sample data, invented and
  labelled `record_source = 'DERIVED'`.
- **Generated** — the rows are written by the PL/SQL when the system runs; none exist at load.

---

## 1. Entities at a glance

| # | Table | One row is | Key | Rows from this extract | Source |
| --- | --- | --- | --- | ---: | --- |
| 1 | `OUTLET` | one shop | `outlet_code` | 1 | Real (name, city, date supplied) |
| 2 | `STAFF` | one employee | `staff_id` | 0 | Derived |
| 3 | `MENU_CATEGORY` | one menu section | `category_id` | 6 | Real |
| 4 | `MENU_ITEM` | one sellable product + variant | `menu_item_id` | 96 | Real |
| 5 | `PRICE_HISTORY` | one price change | `price_history_id` | 96 seeded | Real seed, generated after |
| 6 | `INGREDIENT` | one stock item | `ingredient_id` | 0 | Derived |
| 7 | `MENU_ITEM_INGREDIENT` | one line of a recipe | (`menu_item_id`, `ingredient_id`) | 0 | Derived |
| 8 | `PAYMENT_METHOD` | one way to pay | `method_code` | 2 | Real |
| 9 | `ORDERS` | one receipt header | `order_id` | 550 | Real |
| 10 | `ORDER_LINE` | one product on a receipt | `order_line_id` | 638 | Real |
| 11 | `PAYMENT` | one payment against a receipt | `payment_id` | 550 | Real |
| 12 | `STOCK_MOVEMENT` | one stock in/out movement | `movement_id` | 0 | Generated |
| 13 | `PROMOTION` | one named discount | `promotion_id` | 0 | Derived |
| 14 | `ORDER_PROMOTION` | one discount on one receipt | `order_promotion_id` | 0 | Generated |
| 15 | `AUDIT_LOG` | one audited change | `audit_id` | 0 | Generated |

---

## 2. Table definitions

### 2.1 `OUTLET` — the shops

One row per physical shop. The receipt file only carries the code, so the descriptive columns
have to be supplied for `SHOP001` in Phase IV. **Source:** real code, supplied description.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `outlet_code` | Short code printed on every receipt (`SHOP001`). PK. | Yes | Yes |
| `outlet_name` | Trading name of the shop, as the manager would say it. | Yes | Yes |
| `city` | City the shop trades in. | Yes | No |
| `opening_date` | Day the shop started trading, used for "since opening" reports. | No | No |
| `is_active` | `Y` if the shop is currently trading; `N` retires it without deleting its history. | Yes | No |

### 2.2 `STAFF` — the people who sell

Needed because an order has to be attributable to whoever took it, and because the 20 % discount
rule asks whether the person holds the `MANAGER` role. **Source:** derived — the receipts have
no staff field, so these are invented placeholder people, labelled as such.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `staff_id` | Surrogate key. PK. | Yes | Yes |
| `outlet_code` | Shop where the person works. FK → `OUTLET`. | Yes | No |
| `full_name` | Name used on the till, shift rota and audit trail. | Yes | No |
| `role` | `CASHIER`, `BARISTA` or `MANAGER`; only `MANAGER` may authorise a discount above 20 %. | Yes | No |
| `hire_date` | First day of employment, for the "length of service" report. | Yes | No |
| `is_active` | `Y` while employed; `N` after leaving, so old orders keep a valid reference. | Yes | No |

### 2.3 `MENU_CATEGORY` — menu sections

One row per section the menu is printed under. Six in the source: Coffee, Menu Gedhe, Other,
Tea, Snacks, Add on. **Source:** real.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `category_id` | Surrogate key. PK. | Yes | Yes |
| `category_name` | Section name as it appears on the menu board. | Yes | Yes |

### 2.4 `MENU_ITEM` — the sellable products

One row per product **and** variant, because the variant is what changes the price on the board:
`Americano` hot and iced are two rows, `WHITE` and `WHITE (Arabica)` are two rows. 96 rows,
taken from the catalogue with `ProductId` reused as the key. **Source:** real.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `menu_item_id` | Surrogate key; equals the catalogue's `ProductId` so the source stays traceable. PK. | Yes | Yes |
| `category_id` | Section the item is sold under. FK → `MENU_CATEGORY`. | Yes | No |
| `item_name` | Name the cashier sees, without the variant (`Basic Latte`, `WHITE`). | Yes | No (see below) |
| `variant` | How this version differs (`Ice Arabica`, `Gedhe`, `Hot`); empty when the product has none. | No | No (see below) |
| `unit_price` | Current selling price, tax-inclusive, the value `trg_line_price` copies onto a new line. | Yes | No |
| `description` | What the item is, kept from the catalogue; the basis for the derived recipes. | No | No |
| `is_active` | `Y` if it can be sold today; `N` hides it from the order screen without erasing its sales history. | Yes | No |

**Composite unique:** (`item_name`, `variant`) — no two rows may describe the same drink in the
same version. In this data 56 products have no variant, so `variant` is empty for them; Phase IV
must enforce the uniqueness against the empty value as one value (a function-based unique index
over `NVL(variant, '-')`), otherwise Oracle would allow the same product to be inserted twice.

### 2.5 `PRICE_HISTORY` — every price the menu has had

Answers "what did a latte cost in January" without touching the current price. One seed row per
product at load, then one row per change. **Source:** real seed, generated afterwards.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `price_history_id` | Surrogate key. PK. | Yes | Yes |
| `menu_item_id` | Product whose price changed. FK → `MENU_ITEM`. | Yes | No |
| `old_price` | Price before the change; empty for the seed row, which has no predecessor. | No | No |
| `new_price` | Price from the moment of the change onwards. | Yes | No |
| `changed_by` | Database user or staff member who made the change. | Yes | No |
| `changed_at` | When the change was made. | Yes | No |

### 2.6 `INGREDIENT` — the stock

One row per thing the kitchen counts: beans, milk, syrup, cups. **Source:** derived — the source
has no inventory, so quantities are sample data.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `ingredient_id` | Surrogate key. PK. | Yes | Yes |
| `ingredient_name` | Name used on the stock sheet (`Whole milk`, `Arabica beans`). | Yes | Yes |
| `unit` | Unit the quantity is counted in: `g`, `ml`, `pc`. | Yes | No |
| `qty_on_hand` | Quantity currently in the store; `trg_line_stock` decrements it on every sale. | Yes | No |
| `reorder_level` | Quantity at or below which the low-stock view raises the item. | Yes | No |

`qty_on_hand` is never allowed below zero: the trigger raises `-20001` instead, so the column is
a running balance the database defends, not a number a screen can overwrite.

### 2.7 `MENU_ITEM_INGREDIENT` — the recipe (junction table)

Resolves the many-to-many between products and ingredients: a drink uses several ingredients, and
an ingredient is used by several drinks. **Source:** derived from the catalogue descriptions.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `menu_item_id` | Product being made. Part of the PK. FK → `MENU_ITEM`. | Yes | Yes (with `ingredient_id`) |
| `ingredient_id` | Ingredient consumed. Part of the PK. FK → `INGREDIENT`. | Yes | Yes (with `menu_item_id`) |
| `qty_per_unit` | How much of the ingredient one sold unit of the product consumes, in the ingredient's unit. | Yes | No |

The composite key is the rule: one product cannot be listed twice for the same ingredient. To
change a quantity you update the row, you do not add a second one.

### 2.8 `PAYMENT_METHOD` — the ways to pay

Two rows in this extract (`BCA`, `Cash`); `GoFood` exists in the full source and will be added so
next month's file loads without a schema change. **Source:** real.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `method_code` | Short code stored on the payment (`BCA`, `CASH`, `GOFOOD`). PK. | Yes | Yes |
| `method_name` | Name printed on the receipt and shown on the cash-up. | Yes | Yes |
| `is_cash` | `Y` if the money lands in the drawer and has to be counted at closing. | Yes | No |

### 2.9 `ORDERS` — the receipt header

One row per receipt: who sold it, where, when, and what it came to. The header never computes its
own totals from the screen; `trg_order_totals` recomputes them from the lines. **Source:** real.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `order_id` | Surrogate key. PK. | Yes | Yes |
| `order_no` | Receipt number the customer is given (`SHOP001JAN2500009`). Alternate key. | Yes | Yes |
| `outlet_code` | Shop that made the sale. FK → `OUTLET`. | Yes | No |
| `staff_id` | Person who took the order. FK → `STAFF`. Empty for historical receipts, which name nobody. | No | No |
| `ordered_at` | Date and time of the sale, built from `Date` + `Time`. | Yes | No |
| `status` | `OPEN` (lines still being added), `PAID`, `CLOSED` (paid and final), `CANCELLED`. | Yes | No |
| `net_amount` | Sale value before tax, from the receipt; equals the sum of the lines divided by 1.11. | Yes | No |
| `tax_amount` | The 11 % tax on that receipt. | Yes | No |
| `total_amount` | What the customer owed, tax-inclusive and rounded to the rupiah. | Yes | No |
| `amount_paid` | Sum of the payments recorded against the receipt; `fn_payment_balance` is this against `total_amount`. | Yes | No |
| `loyalty_used` | `Y` when a loyalty card was presented. A flag only: it identifies no customer. | Yes | No |

**Rule on the amounts:** `status` may not become `CLOSED` while `total_amount − amount_paid > 0`
(`fn_payment_balance`), and a paid receipt may not be edited (`-20002`).

### 2.10 `ORDER_LINE` — one product on one receipt

The 638 lines of the extract. **Source:** real.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `order_line_id` | Surrogate key. PK. | Yes | Yes |
| `order_id` | Receipt the line belongs to. FK → `ORDERS`. | Yes | No |
| `menu_item_id` | Product sold. FK → `MENU_ITEM`. | Yes | No |
| `line_no` | Position of the line on the receipt (1, 2, …), the order the till printed. | Yes | Yes (with `order_id`) |
| `quantity` | Units sold on this line; 1 on every line of this extract. | Yes | No |
| `unit_price` | Price actually charged for one unit, copied from `MENU_ITEM.unit_price` at the moment of sale and never recalculated afterwards. | Yes | No |
| `line_total` | `quantity × unit_price`, net of any line discount, as the bill was printed. | Yes | No |

**Composite unique:** (`order_id`, `line_no`) — a receipt cannot have two line 1s. This is the
natural key from the 1NF step, kept alongside the surrogate.

**Why `unit_price` is stored here:** it is not the product's current price. If the shop raises a
price tomorrow, this month's receipts must still add up to what the customer actually paid. That
is the one deliberate redundancy in the schema, and `normalization.md` §9 defends it.

### 2.11 `PAYMENT` — money received

One row per payment. One receipt normally has one; a split payment is a second row, not a second
column. **Source:** real.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `payment_id` | Surrogate key. PK. | Yes | Yes |
| `order_id` | Receipt being paid. FK → `ORDERS`. | Yes | No |
| `method_code` | How it was paid. FK → `PAYMENT_METHOD`. | Yes | No |
| `paid_at` | When the money was received; normally the same minute as `ordered_at` in this extract. | Yes | No |
| `amount` | Amount received. `SUM(amount)` per receipt may not exceed the bill (`-20004`). | Yes | No |
| `status` | `SETTLED`, or `VOID` for a payment reversed by a manager; a void payment still occupies its row. | Yes | No |

**Rules:** no payment may be recorded against a `CANCELLED` order (`-20003`); no payment may take
the receipt above its total (`-20004`).

### 2.12 `STOCK_MOVEMENT` — every change to stock

One row per movement, written by the trigger that causes it, so the ingredient balance can always
be reconstructed. **Source:** generated.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `movement_id` | Surrogate key. PK. | Yes | Yes |
| `ingredient_id` | Ingredient that moved. FK → `INGREDIENT`. | Yes | No |
| `order_id` | Sale that consumed it. FK → `ORDERS`; empty for a purchase, a count correction or waste. | No | No |
| `movement_type` | `SALE`, `PURCHASE`, `ADJUSTMENT`, `WASTE`. | Yes | No |
| `qty` | Signed quantity in the ingredient's unit: negative when stock leaves, positive when it arrives. | Yes | No |
| `moved_at` | When the movement happened. | Yes | No |

### 2.13 `PROMOTION` — a named discount

One row per offer the shop runs, with the window it is valid in. **Source:** derived (the source
records no discounts; only the 16 zero-value receipts hint at one).

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `promotion_id` | Surrogate key. PK. | Yes | Yes |
| `promo_name` | Name staff use (`Happy hour 15 %`, `Loyalty redemption`). | Yes | Yes |
| `discount_pct` | Percentage taken off; above 20 requires a `MANAGER` (`-20005`). | Yes | No |
| `valid_from` | First day the offer applies. | Yes | No |
| `valid_to` | Last day the offer applies; must not be before `valid_from`. | Yes | No |

### 2.14 `ORDER_PROMOTION` — discounts applied (junction table)

Resolves the many-to-many between receipts and promotions: one receipt can carry more than one
offer, and one offer applies to many receipts. It is also where the amount actually taken off is
frozen, because the percentage may change later. **Source:** generated.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `order_promotion_id` | Surrogate key. PK. | Yes | Yes |
| `order_id` | Discounted receipt. FK → `ORDERS`. | Yes | No |
| `promotion_id` | Offer applied. FK → `PROMOTION`. | Yes | No |
| `discount_pct` | Percentage applied at the time, copied so the receipt keeps its own arithmetic. | Yes | No |
| `discount_amount` | Money taken off that receipt by this offer. | Yes | No |

**Composite unique:** (`order_id`, `promotion_id`) — the same offer cannot be applied twice to one
receipt.

**Open decision (from `normalization.md` §8 item 10):** the 16 zero-value loyalty receipts should
load as a 100 % `Loyalty redemption` promotion rather than as a discount, because a 100 % discount
would be refused by the `-20005` rule. That rule is about protecting the shop from an unauthorised
discount; a loyalty redemption is not one.

### 2.15 `AUDIT_LOG` — what changed, and who changed it

One row per audited action: a price change, a deletion, a refused operation. **Source:** generated.

| Column | Meaning | Required | Unique |
| --- | --- | --- | --- |
| `audit_id` | Surrogate key. PK. | Yes | Yes |
| `table_name` | Table the change happened in (`MENU_ITEM`, `ORDERS`). | Yes | No |
| `record_key` | Key of the affected row, as text, so one log can hold keys of any type. | Yes | No |
| `action` | `INSERT`, `UPDATE`, `DELETE` or `REFUSED`. | Yes | No |
| `old_value` | Value before the change; empty for an insert or a refused attempt. | No | No |
| `new_value` | Value after the change; empty for a delete. | No | No |
| `db_user` | Oracle user that made the change (`ORA_LOGIN`), which is what makes the log trustworthy. | Yes | No |
| `logged_at` | When the row was written. | Yes | No |

**No foreign key, deliberately.** The log has to outlive the rows it describes and must be able
to point at any table, including ones added later, so the reference is a name plus a key rather
than a constraint. This is the one place where a text reference is the right design.

---

## 3. Relationships, cardinality and optionality

Read each row as: *one* parent — *how many* children — and *may the child exist without the
parent*.

| # | Parent | Child | Cardinality | Optionality | On delete |
| --- | --- | --- | --- | --- | --- |
| 1 | `OUTLET` | `STAFF` | 1 — 1..* | Mandatory: every staff member belongs to one shop | Restrict |
| 2 | `OUTLET` | `ORDERS` | 1 — 1..* | Mandatory: every receipt was rung up somewhere | Restrict |
| 3 | `STAFF` | `ORDERS` | 1 — 0..* | Optional: a historical receipt may have no staff member | Set NULL |
| 4 | `MENU_CATEGORY` | `MENU_ITEM` | 1 — 1..* | Mandatory: every product is sold under a section | Restrict |
| 5 | `MENU_ITEM` | `ORDER_LINE` | 1 — 0..* | Mandatory on the line: a line cannot name a product that does not exist | Restrict |
| 6 | `MENU_ITEM` | `MENU_ITEM_INGREDIENT` | 1 — 0..* | Mandatory: a recipe row belongs to exactly one product | Cascade |
| 7 | `INGREDIENT` | `MENU_ITEM_INGREDIENT` | 1 — 0..* | Mandatory: a recipe row names an existing ingredient | Restrict |
| 8 | `INGREDIENT` | `STOCK_MOVEMENT` | 1 — 0..* | Mandatory: every movement is about one ingredient | Restrict |
| 9 | `ORDERS` | `ORDER_LINE` | 1 — 1..* | Mandatory: a receipt with no lines is not a sale | Cascade |
| 10 | `ORDERS` | `PAYMENT` | 1 — 0..* | Optional: an open order has no payment yet | Restrict |
| 11 | `PAYMENT_METHOD` | `PAYMENT` | 1 — 0..* | Mandatory: every payment used a defined method | Restrict |
| 12 | `ORDERS` | `ORDER_PROMOTION` | 1 — 0..* | Mandatory: a discount row belongs to one receipt | Cascade |
| 13 | `PROMOTION` | `ORDER_PROMOTION` | 1 — 0..* | Mandatory: a discount names an existing offer | Restrict |
| 14 | `ORDERS` | `STOCK_MOVEMENT` | 1 — 0..* | Optional: purchases and stock counts have no order | Set NULL |
| 15 | `MENU_ITEM` | `PRICE_HISTORY` | 1 — 0..* | Mandatory: a price change is about one product | Cascade |
| 16 | — | `AUDIT_LOG` | none | No constraint: the log references rows by name and key | — |

**What the extract proves about these cardinalities:** all 550 receipts have at least one line
(minimum 1, maximum 2), so relationship 9 is `1 — 1..*` in practice, not `0..*`. Every receipt has
exactly one payment, so relationship 10 is `1 — 0..*` in the model and one row in the data. No
receipt carries a promotion, which is why `ORDER_PROMOTION` is empty until the loyalty decision
in §2.14 is applied.

**The two many-to-many relationships** are 6/7 (products ↔ ingredients, through
`MENU_ITEM_INGREDIENT`) and 12/13 (receipts ↔ promotions, through `ORDER_PROMOTION`). Neither can
be drawn as a direct link, which is exactly why the junction tables exist.

---

## 4. Business rules and where they live

Every rule in the project README is enforced by the database, not by a screen. This table says
which columns each rule touches, so a reviewer can see the rule has a place to live.

| Rule | Enforced by | Columns involved | Error |
| --- | --- | --- | --- |
| A line is priced from the menu, never typed by the cashier | `trg_line_price` (BEFORE INSERT) | `ORDER_LINE.unit_price` ← `MENU_ITEM.unit_price` | — |
| A line cannot have a negative or zero quantity | `trg_line_price` | `ORDER_LINE.quantity` | `-20001`-family |
| A sale cannot consume stock the shop does not have | `trg_line_stock` (AFTER INSERT) | `INGREDIENT.qty_on_hand`, `MENU_ITEM_INGREDIENT.qty_per_unit` | `-20001` |
| Every sale leaves a stock trail | `trg_line_stock` | `STOCK_MOVEMENT.qty`, `order_id` | — |
| The header totals always equal the sum of the lines | `trg_order_totals` | `ORDERS.net_amount`, `tax_amount`, `total_amount` | — |
| A paid receipt cannot be edited | `trg_order_totals` | `ORDERS.status`, `amount_paid` | `-20002` |
| No payment on a cancelled order | `trg_payment_guard` | `ORDERS.status`, `PAYMENT.amount` | `-20003` |
| No payment above the bill | `trg_payment_guard` | `PAYMENT.amount`, `ORDERS.total_amount` | `-20004` |
| No closure while money is owed | `sp_close_order` + `fn_payment_balance` | `ORDERS.status`, `amount_paid`, `total_amount` | `-20006`-family |
| A discount above 20 % needs a manager | `sp_apply_promotion` | `PROMOTION.discount_pct`, `ORDER_PROMOTION.discount_amount`, `STAFF.role` | `-20005` |
| Stock never goes negative | `INGREDIENT.qty_on_hand` check + trigger | `qty_on_hand` | `-20001` |
| A price change is history, not an edit | `trg_price_audit` | `PRICE_HISTORY.old_price`, `new_price`, `changed_by` | — |
| Deleting an order is visible forever | `trg_order_audit` | `AUDIT_LOG.action`, `record_key`, `db_user` | — |

The two error codes not fixed in the README (`-20006` and the quantity code) are marked as such
rather than invented; Phase IV assigns them when the package is written.

---

## 5. Summary of keys

| Table | Primary key | Alternate keys | Foreign keys |
| --- | --- | --- | --- |
| `OUTLET` | `outlet_code` | — | — |
| `STAFF` | `staff_id` | — | `outlet_code` → OUTLET |
| `MENU_CATEGORY` | `category_id` | `category_name` | — |
| `MENU_ITEM` | `menu_item_id` | (`item_name`, `variant`) | `category_id` → MENU_CATEGORY |
| `PRICE_HISTORY` | `price_history_id` | — | `menu_item_id` → MENU_ITEM |
| `INGREDIENT` | `ingredient_id` | `ingredient_name` | — |
| `MENU_ITEM_INGREDIENT` | (`menu_item_id`, `ingredient_id`) | — | both, → MENU_ITEM / INGREDIENT |
| `PAYMENT_METHOD` | `method_code` | `method_name` | — |
| `ORDERS` | `order_id` | `order_no` | `outlet_code` → OUTLET, `staff_id` → STAFF |
| `ORDER_LINE` | `order_line_id` | (`order_id`, `line_no`) | `order_id` → ORDERS, `menu_item_id` → MENU_ITEM |
| `PAYMENT` | `payment_id` | — | `order_id` → ORDERS, `method_code` → PAYMENT_METHOD |
| `STOCK_MOVEMENT` | `movement_id` | — | `ingredient_id` → INGREDIENT, `order_id` → ORDERS |
| `PROMOTION` | `promotion_id` | `promo_name` | — |
| `ORDER_PROMOTION` | `order_promotion_id` | (`order_id`, `promotion_id`) | `order_id` → ORDERS, `promotion_id` → PROMOTION |
| `AUDIT_LOG` | `audit_id` | — | none (by design) |

Sixteen foreign keys in total, two composite primary keys (`MENU_ITEM_INGREDIENT` and nothing
else — `ORDER_LINE` keeps a surrogate) and seven alternate keys, which are the business keys the
shop actually says out loud: the receipt number, the product and its variant, the section name,
the stock item, the payment method, the promotion name and the line position.
---

# Phase IV — the physical design

*Added for Phase IV. Sections 1–5 above are the Phase II logical design and are left as they
were; everything below turns that design into the Oracle tables in `database/ddl/`, with data
types, the reason for each column, the foreign-key decision table and the indexing and view
decisions.*

The final ERD for these tables is [`erd.png`](erd.png), drawn by
[`../../tools/make_physical_erd.py`](../../tools/make_physical_erd.py). The Phase II logical
diagram is kept beside it as [`erd_logical.png`](erd_logical.png), so the change from logical to
physical can be seen at a glance.

## 6. Types, constraints and the reason for every column

Five conventions apply to every table below:

- **Surrogate keys are `NUMBER` identity columns** (`GENERATED BY DEFAULT ON NULL AS IDENTITY`).
  `BY DEFAULT` rather than `ALWAYS` because the load writes the catalogue's own `ProductId` into
  `MENU_ITEM` and the receipt order into `ORDERS`, which keeps the source traceable. Each identity
  starts above the values the load uses, so the next real row never collides with a loaded one.
- **Money is `NUMBER(12,2)`** except `ORDERS.net_amount` and `ORDERS.tax_amount`, which are
  `NUMBER(12,3)` because the till prints them with three decimals (20720.721 + 2279.279 = 23000).
- **Moments are `TIMESTAMP`**, not `DATE`, because the extract carries seconds and two receipts can
  fall in the same minute.
- **Flags are `CHAR(1)`** with `CHECK (… IN ('Y','N'))`, never `VARCHAR2(1)`, so a stray space
  cannot make a flag truthy.
- **Every constraint is named** with the convention the brief requires: `pk_`, `fk_<child>_<parent>`,
  `uq_`, `ck_`, `idx_`, `vw_`. No constraint is left with a `SYS_C…` name, and all of them are
  `ENABLED` and `VALIDATED` — `database/tests/08_constraint_tests.sql` prints the status list.

### 6.1 `OUTLET`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `outlet_code` | `VARCHAR2(10)` | No | `pk_outlet` | The code printed on every receipt (`SHOP001`). Natural key: it is what the source file carries, and a surrogate would only add a join. |
| `outlet_name` | `VARCHAR2(80)` | No | `uq_outlet_outlet_name` | Trading name for reports and receipts. Unique because two shops cannot trade under one name. |
| `city` | `VARCHAR2(60)` | No | — | Used to group shops by town; every shop trades somewhere, so not null. |
| `opening_date` | `DATE` | Yes | — | "Since opening" reports. Optional because the manager may not know the exact day for an older shop. |
| `is_active` | `CHAR(1)` | No | `ck_outlet_is_active`, default `'Y'` | A closed shop is retired, never deleted, because its receipts must survive. |

### 6.2 `STAFF`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `staff_id` | `NUMBER(10)` | No | `pk_staff` | Surrogate: names repeat and change, and the receipt must keep pointing at the same person. |
| `outlet_code` | `VARCHAR2(10)` | No | `fk_staff_outlet` | The shop the person works in. A person belongs to exactly one shop. |
| `full_name` | `VARCHAR2(80)` | No | — | Name on the rota and the audit trail. Not unique: two people can share a name. |
| `role` | `VARCHAR2(10)` | No | `ck_staff_role` | `CASHIER`, `BARISTA` or `MANAGER`. The 20 % discount rule asks for `MANAGER`, so the list must be closed. |
| `hire_date` | `DATE` | No | `ck_staff_hire_date` | Length-of-service report. The check refuses a future date, which is a typing error, not a plan. |
| `is_active` | `CHAR(1)` | No | `ck_staff_is_active`, default `'Y'` | A leaver is flagged, so old orders keep a valid staff row. |

### 6.3 `MENU_CATEGORY`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `category_id` | `NUMBER(10)` | No | `pk_menu_category` | Surrogate: the section name is the business key and may be renamed ("Menu Gedhe" → "Large"), which must not touch 96 products. |
| `category_name` | `VARCHAR2(60)` | No | `uq_menu_category_category_name` | Printed on the menu board. Unique because the board cannot list "Coffee" twice. |

### 6.4 `MENU_ITEM`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `menu_item_id` | `NUMBER(10)` | No | `pk_menu_item` | Surrogate, and equal to the catalogue's `ProductId` so every row can be traced to the source file. |
| `category_id` | `NUMBER(10)` | No | `fk_menu_item_category` | Every product is sold under one section. |
| `item_name` | `VARCHAR2(100)` | No | part of `uq_menu_item_item_variant` | What the cashier reads. 100 characters because the longest catalogue name is 34. |
| `variant` | `VARCHAR2(60)` | Yes | part of `uq_menu_item_item_variant` | `Ice Arabica`, `Gedhe`, `Hot`; NULL when the product has one version only. Nullable because 56 of the 96 products have no variant. |
| `unit_price` | `NUMBER(12,2)` | No | `ck_menu_item_unit_price` | Current tax-inclusive price. The check is `>= 0`, not `> 0`, because the two "Add on" products are free. |
| `description` | `VARCHAR2(400)` | Yes | — | The catalogue's description, kept as the basis for the derived recipes. Optional: a new item can be created before it is described. |
| `is_active` | `CHAR(1)` | No | `ck_menu_item_is_active`, default `'Y'` | Withdrawn items are hidden, never deleted, because their lines are in the sales history. |

**The unique rule that is not a constraint.** `UNIQUE (item_name, variant)` would not work:
Oracle treats every NULL as different, so `Americano` with an empty variant could be inserted
twice. The rule is a unique function-based index, `uq_menu_item_item_variant` on
`(item_name, NVL(variant,'-'))`, created in `03_indexes.sql`. It is still a unique rule, it just
cannot be written as a `UNIQUE` constraint.

### 6.5 `PRICE_HISTORY`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `price_history_id` | `NUMBER(10)` | No | `pk_price_history` | Surrogate: one product has many prices over time, so the product key cannot be the primary key. |
| `menu_item_id` | `NUMBER(10)` | No | `fk_price_history_item` | The product whose price changed. |
| `old_price` | `NUMBER(12,2)` | Yes | `ck_price_history_new_price`, `ck_price_history_change` | The price before the change. NULL only on the seed row, which has no predecessor, which is why the change check allows NULL. |
| `new_price` | `NUMBER(12,2)` | No | `ck_price_history_change` | The price from that moment on. Must differ from the old price, otherwise nothing changed. |
| `changed_by` | `VARCHAR2(60)` | No | — | Who made the change: `USER` on the seed, the staff name later. Text rather than a foreign key because the database user is part of the answer. |
| `changed_at` | `TIMESTAMP` | No | default `SYSTIMESTAMP` | When. Defaulted so no caller can forget it. |

### 6.6 `INGREDIENT`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `ingredient_id` | `NUMBER(10)` | No | `pk_ingredient` | Surrogate, so a stock item can be renamed without touching the recipe or the movements. |
| `ingredient_name` | `VARCHAR2(60)` | No | `uq_ingredient_ingredient_name` | Name on the stock sheet. Unique: the storekeeper counts "Whole milk" once. |
| `unit` | `VARCHAR2(5)` | No | `ck_ingredient_unit` | `g`, `ml` or `pc`. A closed list, because mixing grams and millilitres silently is how stock figures stop making sense. |
| `qty_on_hand` | `NUMBER(12,3)` | No | `ck_ingredient_qty_on_hand`, default `0` | Running balance, decremented by the sale trigger. Three decimals because a gram of matcha is a real quantity. Never negative. |
| `reorder_level` | `NUMBER(12,3)` | No | `ck_ingredient_reorder_level`, default `0` | The level at which the low-stock view raises the item. |

### 6.7 `MENU_ITEM_INGREDIENT`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `menu_item_id` | `NUMBER(10)` | No | `pk_menu_item_ingredient` (composite), `fk_menu_item_ingredient_item` | The product being made. Part of the key, so one product cannot list the same ingredient twice. |
| `ingredient_id` | `NUMBER(10)` | No | composite PK, `fk_menu_item_ingredient_ingredient` | The ingredient consumed. |
| `qty_per_unit` | `NUMBER(12,3)` | No | `ck_menu_item_ingredient_qty` | How much one sold unit consumes, in the ingredient's unit. Must be positive: a recipe line that uses nothing is a mistake. |

### 6.8 `PAYMENT_METHOD`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `method_code` | `VARCHAR2(10)` | No | `pk_payment_method` | `BCA`, `CASH`, `GOFOOD`. Short natural key: it is written on the payment and never changes. |
| `method_name` | `VARCHAR2(40)` | No | `uq_payment_method_method_name` | What the cash-up prints. Unique so two codes cannot print the same name. |
| `is_cash` | `CHAR(1)` | No | `ck_payment_method_is_cash`, default `'N'` | Whether the money goes in the drawer and must be counted at closing. |

### 6.9 `ORDERS`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `order_id` | `NUMBER(12)` | No | `pk_orders` | Surrogate. The receipt number is the business key, but it is long text, and every child row would carry it. |
| `order_no` | `VARCHAR2(30)` | No | `uq_orders_order_no` | `SHOP001JAN2500001`, the number the customer quotes. Alternate key. |
| `outlet_code` | `VARCHAR2(10)` | No | `fk_orders_outlet` | The shop that made the sale. |
| `staff_id` | `NUMBER(10)` | Yes | `fk_orders_staff` | Who took the order. Nullable because the historical extract names nobody — and that is exactly why this foreign key is `ON DELETE SET NULL`. |
| `ordered_at` | `TIMESTAMP` | No | — | Date and time of the sale, built from `Date` + `Time`. |
| `status` | `VARCHAR2(10)` | No | `ck_orders_status`, default `'PAID'` | `OPEN`, `PAID`, `CLOSED`, `CANCELLED`. A closed list enforced by the database, not by a screen. |
| `net_amount` | `NUMBER(12,3)` | No | `ck_orders_net_amount` | Sale value before tax, as printed. |
| `tax_amount` | `NUMBER(12,3)` | No | `ck_orders_tax_amount` | The 11 % tax, as printed. |
| `total_amount` | `NUMBER(12,2)` | No | `ck_orders_total_amount`, `ck_orders_amounts` | What the customer owed. The check proves net + tax = total, rounded to the rupiah. |
| `amount_paid` | `NUMBER(12,2)` | No | `ck_orders_amount_paid`, default `0` | Sum of the payments. Kept on the header so "money still owed" is one subtraction, not a subquery on every screen. |
| `loyalty_used` | `CHAR(1)` | No | `ck_orders_loyalty_used`, default `'N'` | Whether a loyalty card was presented. A flag only: the extract identifies no customer. |

### 6.10 `ORDER_LINE`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `order_line_id` | `NUMBER(12)` | No | `pk_order_line` | Surrogate; the natural key is the receipt plus the line number. |
| `order_id` | `NUMBER(12)` | No | `fk_order_line_order` | The receipt the line belongs to. `ON DELETE CASCADE`, because a line without a receipt is nonsense. |
| `menu_item_id` | `NUMBER(10)` | No | `fk_order_line_menu_item` | The product sold. `NO ACTION`, because a product that has sold must stay on record. |
| `line_no` | `NUMBER(3)` | No | `uq_order_line_order_line_no`, `ck_order_line_line_no` | Position on the receipt (1, 2). Part of the alternate key with `order_id`; a receipt cannot have two line 1s. |
| `quantity` | `NUMBER(6,3)` | No | `ck_order_line_quantity`, default `1` | Units sold. Three decimals so a half portion is possible later; positive, because a zero line is not a sale. |
| `unit_price` | `NUMBER(12,2)` | No | `ck_order_line_unit_price` | Price actually charged, copied from the menu at the moment of sale and never recalculated. |
| `line_total` | `NUMBER(12,2)` | No | `ck_order_line_total` | What the bill printed. The check proves it equals `quantity × unit_price`, so a screen cannot write a total that disagrees with its own quantities. |

### 6.11 `PAYMENT`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `payment_id` | `NUMBER(12)` | No | `pk_payment` | Surrogate: a receipt can have more than one payment, so the receipt key cannot identify a payment. |
| `order_id` | `NUMBER(12)` | No | `fk_payment_order` | The receipt being paid. `NO ACTION`: money received is financial history and is never cascaded away. |
| `method_code` | `VARCHAR2(10)` | No | `fk_payment_method` | How it was paid. |
| `paid_at` | `TIMESTAMP` | No | — | When the money arrived; normally the same minute as the order. |
| `amount` | `NUMBER(12,2)` | No | `ck_payment_amount` | Amount received. `>= 0`, because the 16 loyalty receipts were settled by a redemption and the till recorded 0 cash against them; a `> 0` check would make the real extract unloadable. |
| `status` | `VARCHAR2(10)` | No | `ck_payment_status`, default `'SETTLED'` | `SETTLED`, or `VOID` when a manager reverses it. A void payment keeps its row so the reversal is visible. |

### 6.12 `STOCK_MOVEMENT`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `movement_id` | `NUMBER(12)` | No | `pk_stock_movement` | Surrogate: one ingredient moves many times. |
| `ingredient_id` | `NUMBER(10)` | No | `fk_stock_movement_ingredient` | What moved. Every movement is about exactly one ingredient. |
| `order_id` | `NUMBER(12)` | Yes | `fk_stock_movement_order` | The sale that consumed it, NULL for a purchase, a count or waste. `ON DELETE SET NULL`, so a removed receipt does not remove the stock trail. |
| `movement_type` | `VARCHAR2(12)` | No | `ck_stock_movement_type` | `SALE`, `PURCHASE`, `ADJUSTMENT`, `WASTE`. |
| `qty` | `NUMBER(12,3)` | No | `ck_stock_movement_qty`, `ck_stock_movement_sign` | Signed quantity. The sign check ties the direction to the type: a sale is negative, a purchase positive, a movement is never zero. |
| `moved_at` | `TIMESTAMP` | No | default `SYSTIMESTAMP` | When it happened. Defaulted so a trigger cannot forget it. |

### 6.13 `PROMOTION`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `promotion_id` | `NUMBER(10)` | No | `pk_promotion` | Surrogate, because the offer name may be reworded next season. |
| `promo_name` | `VARCHAR2(60)` | No | `uq_promotion_promo_name` | Name the staff use. Unique so the same offer is not created twice. |
| `discount_pct` | `NUMBER(5,2)` | No | `ck_promotion_discount_pct` | Percentage taken off, between 0 and 100. `100` is allowed because a loyalty redemption is a full discount, and it is a manager decision stored in `ORDER_PROMOTION`. |
| `valid_from` | `DATE` | No | — | First day the offer applies. |
| `valid_to` | `DATE` | No | `ck_promotion_valid_dates` | Last day. The check refuses an end before the start. |

### 6.14 `ORDER_PROMOTION`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `order_promotion_id` | `NUMBER(12)` | No | `pk_order_promotion` | Surrogate; the natural key is receipt plus offer. |
| `order_id` | `NUMBER(12)` | No | `fk_order_promotion_order` | The discounted receipt. `ON DELETE CASCADE`. |
| `promotion_id` | `NUMBER(10)` | No | `fk_order_promotion_promotion` | The offer applied. `NO ACTION`, so a used offer cannot be deleted. |
| `discount_pct` | `NUMBER(5,2)` | No | `ck_order_promotion_discount_pct` | The percentage at the time, copied, so a later change to the offer does not rewrite old receipts. |
| `discount_amount` | `NUMBER(12,2)` | No | `ck_order_promotion_discount_amount` | Money taken off this receipt by this offer. |

### 6.15 `AUDIT_LOG`

| Column | Type | Null? | Constraint | Why |
| --- | --- | --- | --- | --- |
| `audit_id` | `NUMBER(12)` | No | `pk_audit_log` | Surrogate. |
| `table_name` | `VARCHAR2(30)` | No | — | Which table changed. Text, not a foreign key: the log must survive the table. |
| `record_key` | `VARCHAR2(60)` | No | — | The key of the affected row, as text, so one log can hold keys of any type. |
| `action` | `VARCHAR2(10)` | No | `ck_audit_log_action` | `INSERT`, `UPDATE`, `DELETE` or `REFUSED`. |
| `old_value` | `VARCHAR2(400)` | Yes | — | Value before; NULL for an insert or a refused attempt. |
| `new_value` | `VARCHAR2(400)` | Yes | — | Value after; NULL for a delete. |
| `db_user` | `VARCHAR2(60)` | No | default `USER` | The Oracle user, which is what makes the log trustworthy: it cannot be typed by the application. |
| `logged_at` | `TIMESTAMP` | No | default `SYSTIMESTAMP` | When. |

## 7. Why each table exists, and why it is in 3NF

`normalization.md` shows the UNF → 1NF → 2NF → 3NF steps on real receipts; this is the short
version, table by table, in the form the brief asks for.

| Table | Purpose — one row is | 3NF in one line | Key choice |
| --- | --- | --- | --- |
| `OUTLET` | one shop | Only the shop's own facts, keyed by the shop code; nothing about orders. | Natural: the code is on every receipt. |
| `STAFF` | one employee | Name, role and hire date depend on the person, not on the shop; the shop is only a reference. | Surrogate: names are not stable identifiers. |
| `MENU_CATEGORY` | one menu section | The section name depends on the section alone. | Surrogate, with the name unique. |
| `MENU_ITEM` | one product and variant | Price and name depend on the product+variant; the section is a reference, so no section name is repeated. | Surrogate, equal to the source `ProductId`. |
| `PRICE_HISTORY` | one price change | The price depends on the product *and the moment*; the pair is the real key, which is why a separate table exists. Keeping the old price on `MENU_ITEM` would repeat history. | Surrogate over the (item, time) pair. |
| `INGREDIENT` | one stock item | Quantity and reorder level depend on the ingredient alone. | Surrogate; name unique. |
| `MENU_ITEM_INGREDIENT` | one line of a recipe | The quantity depends on the pair (product, ingredient), not on either alone — the classic many-to-many resolved by a junction. | Composite PK, no surrogate: the pair *is* the identity. |
| `PAYMENT_METHOD` | one way to pay | The method name and cash flag depend on the code. | Natural short code. |
| `ORDERS` | one receipt header | Totals, status and time depend on the receipt; the shop and cashier are references, so their names are not repeated 550 times. | Surrogate, with the receipt number unique. |
| `ORDER_LINE` | one product on one receipt | The line price and total depend on the receipt and the line position. The product's name is *not* copied — only the price, because the price at sale time is a fact about the line, not about today's menu. | Surrogate, with (`order_id`,`line_no`) unique. |
| `PAYMENT` | one payment | Amount and time depend on the payment, not on the receipt. A second payment is a second row, not a second column — that is the repeating group removed. | Surrogate. |
| `STOCK_MOVEMENT` | one stock movement | Quantity and time depend on the movement; the ingredient is a reference. | Surrogate. |
| `PROMOTION` | one named offer | Percentage and validity depend on the offer. | Surrogate; name unique. |
| `ORDER_PROMOTION` | one discount on one receipt | The percentage applied and the money given depend on the pair (receipt, offer) — another junction, and the place the frozen values live. | Surrogate; pair unique. |
| `AUDIT_LOG` | one audited action | Every column describes the action itself. Deliberately unnormalised in one respect: it stores the table name as text so it can outlive any table. | Surrogate. |

**The one redundancy, defended.** `ORDER_LINE.unit_price` repeats `MENU_ITEM.unit_price`. It is not
a 3NF violation, because it is a different fact: the price *charged then*, not the price *now*.
Removing it would make last month's receipts change when today's price changes, which is worse than
one copied number. `normalization.md` §9 has the longer argument.

## 8. Referential actions

Oracle supports three of the four rules the brief lists. `RESTRICT` is not an Oracle keyword — it is
MySQL/PostgreSQL — so `NO ACTION`, Oracle's default, is what this project writes when a parent must
not disappear.

| Rule | Oracle support | What happens when the parent changes | When and why to apply it |
| --- | --- | --- | --- |
| `ON DELETE CASCADE` | Supported | Every child row is deleted with the parent, automatically, in the same statement. | When the child has no meaning without the parent: a line without its receipt, a recipe without its product, a discount without its receipt, a price change without its product. |
| `ON DELETE SET NULL` | Supported, if the foreign key column is nullable | The child rows stay; their foreign key column becomes NULL. | When the child is still a fact on its own: a receipt stays a sale when the cashier leaves, and a stock movement stays a movement when the receipt is removed. |
| `NO ACTION` (default) | Supported; `RESTRICT` is not an Oracle keyword | The delete is refused with `ORA-02292` while any child row exists. | When history must be protected: a shop with receipts, a category with products, a product that has sold, a payment against a receipt, an offer that has been used. Retire these rows with `is_active` instead of deleting them. |
| `ON UPDATE CASCADE` | **Not supported** in Oracle | Nothing automatic; Oracle has no clause for it. | Never available. This project never updates a primary key; see below. |

### 8.1 The foreign-key decision table

| Foreign key | Child table | Parent table | Rule | Why this rule |
| --- | --- | --- | --- | --- |
| `fk_staff_outlet` | `STAFF` | `OUTLET` | `NO ACTION` | A shop with staff is closed, not deleted; deleting it would orphan the rota. |
| `fk_orders_outlet` | `ORDERS` | `OUTLET` | `NO ACTION` | Sales history must never be lost because a shop was removed. |
| `fk_orders_staff` | `ORDERS` | `STAFF` | `ON DELETE SET NULL` | The receipt is a sale whether or not the cashier still works there; `staff_id` is nullable for exactly this. |
| `fk_menu_item_category` | `MENU_ITEM` | `MENU_CATEGORY` | `NO ACTION` | A section that still has products cannot vanish from under them. |
| `fk_order_line_menu_item` | `ORDER_LINE` | `MENU_ITEM` | `NO ACTION` | A product that has sold is retired with `is_active='N'`; deleting it would erase what customers bought. |
| `fk_menu_item_ingredient_item` | `MENU_ITEM_INGREDIENT` | `MENU_ITEM` | `ON DELETE CASCADE` | A recipe line has no meaning without its product. |
| `fk_menu_item_ingredient_ingredient` | `MENU_ITEM_INGREDIENT` | `INGREDIENT` | `NO ACTION` | An ingredient still used in a recipe should be counted down, not deleted. |
| `fk_stock_movement_ingredient` | `STOCK_MOVEMENT` | `INGREDIENT` | `NO ACTION` | The stock trail must keep naming its item. |
| `fk_order_line_order` | `ORDER_LINE` | `ORDERS` | `ON DELETE CASCADE` | A line cannot exist without its receipt. |
| `fk_payment_order` | `PAYMENT` | `ORDERS` | `NO ACTION` | Money received is financial history; the delete is refused instead, and the PL/SQL refuses to delete a paid receipt first. |
| `fk_payment_method` | `PAYMENT` | `PAYMENT_METHOD` | `NO ACTION` | A payment must use a method the shop has defined. |
| `fk_order_promotion_order` | `ORDER_PROMOTION` | `ORDERS` | `ON DELETE CASCADE` | A discount row belongs to its receipt. |
| `fk_order_promotion_promotion` | `ORDER_PROMOTION` | `PROMOTION` | `NO ACTION` | An offer that has been used stays on record; it is ended by `valid_to`, not deleted. |
| `fk_stock_movement_order` | `STOCK_MOVEMENT` | `ORDERS` | `ON DELETE SET NULL` | A purchase or a stock count has no receipt, and a sale's movement is still a stock fact if the receipt is removed. |
| `fk_price_history_item` | `PRICE_HISTORY` | `MENU_ITEM` | `ON DELETE CASCADE` | A price change is about one product and nothing else. |

All three supported rules are used across the fifteen foreign keys: `CASCADE` four times,
`SET NULL` twice, `NO ACTION` nine times.
`database/tests/09_cascade_tests.sql` demonstrates one of each with real counts before and after.

### 8.2 Key updates without `ON UPDATE CASCADE`

Oracle does not have `ON UPDATE CASCADE`, and this schema never needs it, because **no primary key
value is ever updated**. Every key is either a surrogate identity number (written once) or a short
code that is corrected only by the same administrative action that would also fix its children.
When a business key does have to change — a receipt number entered wrongly, a shop code replaced —
the change is made in one transaction that updates the parent and the children together, or the row
is inserted with the new key and the old one is retired. The database enforces the other half of the
rule for free: an `UPDATE` of a parent key that would leave children behind is refused with
`ORA-02292`, exactly like a delete, so a half-finished renumbering cannot be committed by accident.

## 9. Indexes

Every foreign key has an index of its own, because Oracle does not create one and the cost is paid
twice: joins scan the child table, and a parent delete (especially with `CASCADE`) locks all of it.
Two indexes are already implied by a constraint and are not duplicated: `ORDER_LINE.order_id` is the
leading column of `uq_order_line_order_line_no`, and `ORDER_PROMOTION.order_id` of
`uq_order_promotion_order_promotion`.

| Index | Columns | Justification |
| --- | --- | --- |
| `idx_staff_outlet_code` | `STAFF(outlet_code)` | FK; the staff list is read per shop. |
| `idx_orders_outlet_code` | `ORDERS(outlet_code)` | FK; daily sales are reported per shop. |
| `idx_orders_staff_id` | `ORDERS(staff_id)` | FK; "sales by cashier", and the `SET NULL` on a leaver. |
| `idx_menu_item_category_id` | `MENU_ITEM(category_id)` | FK; the menu screen reads section by section. |
| `idx_order_line_menu_item_id` | `ORDER_LINE(menu_item_id)` | FK; the best-seller report joins on it. This is the index the execution plan comparison uses. |
| `idx_menu_item_ingredient_ingredient_id` | `MENU_ITEM_INGREDIENT(ingredient_id)` | FK (the other side is the composite PK). |
| `idx_stock_movement_ingredient_id` | `STOCK_MOVEMENT(ingredient_id)` | FK; the stock report reads per ingredient. |
| `idx_stock_movement_order_id` | `STOCK_MOVEMENT(order_id)` | FK; `SET NULL` on a deleted receipt scans this column. |
| `idx_payment_order_id` | `PAYMENT(order_id)` | FK; the balance of a receipt sums its payments. |
| `idx_payment_method_code` | `PAYMENT(method_code)` | FK; the cash-up groups by method. |
| `idx_order_promotion_promotion_id` | `ORDER_PROMOTION(promotion_id)` | FK (the other side is the pair unique). |
| `idx_price_history_menu_item_id` | `PRICE_HISTORY(menu_item_id)` | FK; "what did this cost before" is a lookup by product. |
| `idx_orders_outlet_ordered_at` | `ORDERS(outlet_code, ordered_at)` | **Composite**: the daily report filters one shop over a date range and sorts by time. |
| `idx_payment_method_paid_at` | `PAYMENT(method_code, paid_at)` | **Composite**: the cash-up asks for one method over one day. |
| `idx_orders_month` | `ORDERS(TO_CHAR(ordered_at,'YYYY-MM'))` | **Function-based**: the monthly report groups by that expression, which a plain index on `ordered_at` cannot serve. |
| `uq_menu_item_item_variant` | `MENU_ITEM(item_name, NVL(variant,'-'))` | **Unique function-based**: enforces one row per product and variant when the variant is empty. |

The plan comparison is `queries/05_execution_plan.sql`: the same query, once with
`idx_order_line_menu_item_id` invisible (full table scan) and once visible (index range scan), with
`DBMS_XPLAN` output and the consistent-get counts for the screenshot.

## 10. Views

| View | Kind | What it is for |
| --- | --- | --- |
| `vw_order_detail` | reporting | Six tables joined into one row per receipt line, with names instead of keys. Feeds the sales report and the order-history page. |
| `vw_daily_sales` | summary, `GROUP BY` | Receipts, items and money per trading day — the number the owner asks for every evening. |
| `vw_menu_sales` | summary, `GROUP BY` | Units and revenue per product, including products that never sold (left join), which is how a dead item is spotted. |
| `vw_low_stock` | operational | Ingredients at or below their reorder level, with the shortfall. |
| `vw_active_menu` | protected, `WITH CHECK OPTION` | The menu the price clerk may edit. The check option refuses an update that would set `is_active='N'` through a view that only lists active products: the row would otherwise vanish from the screen that is meant to fix it. |
| `vw_staff_directory` | protected, `WITH READ ONLY` | What the order screen may read about staff. No screen has any business writing to `STAFF`, so the view removes the possibility rather than trusting the screen. |

## 11. The load, in numbers

`database/dml/` runs in three steps: `05_staging_load.sql` (external tables → text staging),
`06_clean.sql` (trim, convert, merge, split, match, with a row count per step in `stg_clean_log`),
`07_load_tables.sql` (parents before children). What the tables hold afterwards:

| Table | Rows | Where they come from |
| --- | ---: | --- |
| `OUTLET` | 1 | supplied description of `SHOP001` |
| `STAFF` | 5 | derived (sample people) |
| `MENU_CATEGORY` | 6 | distinct sections in the catalogue |
| `MENU_ITEM` | 96 | catalogue, `ProductId` kept as the key |
| `PRICE_HISTORY` | 96 | one seed row per product |
| `INGREDIENT` | 12 | derived (sample stock) |
| `MENU_ITEM_INGREDIENT` | 300 | derived from the catalogue categories |
| `PAYMENT_METHOD` | 3 | 2 from the receipts, `GOFOOD` added |
| `ORDERS` | 550 | the six receipt files |
| `ORDER_LINE` | 638 | the `Items` cell, split and matched |
| `PAYMENT` | 550 | one per receipt, 16 of them at 0 (loyalty) |
| `STOCK_MOVEMENT` | 0 | written by the Phase V trigger, not by the load |
| `PROMOTION` | 1 | the loyalty redemption Phase II decided on |
| `ORDER_PROMOTION` | 16 | the 16 loyalty receipts, at 100 % |
| `AUDIT_LOG` | 0 | written by the Phase V triggers |

`database/tests/10_validation.sql` compares staging with the tables, looks for orphans, checks the
constraint status and recomputes the Phase II figures: 550 receipts, 638 lines, 13,542,000 RWF
gross, 433 BCA + 117 cash, and 16 loyalty redemptions.
