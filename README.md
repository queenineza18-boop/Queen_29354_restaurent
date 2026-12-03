# Restaurant Order and Sales Tracking System (ROSTS)

Queen Ineza · Student ID 29354 · Group C
INSY 8311 Database Development with PL/SQL · Instructor: Eric Maniraguha

A small restaurant's orders, bills, payments and stock, kept in one Oracle database with
the rules written in PL/SQL, and a browser screen on top so a cashier never does the
arithmetic by hand.

## 1. Problem

Rwanda's food service sector is large and mostly small. The 2023 Establishment Census
counted 269,326 establishments; accommodation and food service is 23.0 % of them, and
employs 12.9 % of the country's 927,739 workers. 92.2 % of these businesses have fewer
than four staff (NISR, 2024).

At that size the work is on paper. A waiter writes on a pad, the cashier re-adds the bill,
mobile money and the cash drawer are matched at closing, and stock is counted by eye once
a week. That gives five daily problems:

1. A bill re-added under pressure is a wrong total, a dispute, or an unauthorised discount.
2. The receipt and the payment sit in different places, so the cash-up does not balance and the gap goes unnoticed.
3. Stock is not linked to sales, so milk runs out at 12:30 or is thrown away.
4. A changed price or a deleted order leaves no trace and belongs to nobody.
5. Sales questions ("best seller", "busiest hour", "last Tuesday") are answered from memory.

Research says the same. Staff in restaurants with a management system report easier work
and higher sales, but rate the technical cost high, and small restaurants are the least
positive (Memis Kocaman, 2021). A system for one restaurant has to follow that
restaurant's own process and its perishable stock or it will not be used (Zamora Saltos &
Rodríguez Borges, 2024). One database with the logic inside it, reached from a free
browser screen, needs no licence per till and no separate server.

## 2. Solution

One Oracle pluggable database, `grpc_29354_queen_rosts_db`, with fifteen normalised
tables and every rule in PL/SQL, so a wrong state cannot be stored by any client.

- **Billing.** `sp_place_order` writes the receipt and its lines in one transaction; a trigger prices each line from `MENU_ITEM`, a function computes net, tax and total.
- **Stock.** Each sold line writes a `STOCK_MOVEMENT` row and lowers `INGREDIENT.qty_on_hand` through the recipe table; if the stock cannot cover the line the order is rolled back (`-20001`).
- **Payment.** `sp_record_payment` records money against a receipt; triggers refuse a payment on a cancelled order (`-20003`), a payment above the bill (`-20004`), and any edit to a paid order (`-20002`).
- **Discounts.** Anything above 20 % needs the `MANAGER` role (`-20005`).
- **Audit.** `AUDIT_LOG` keeps the old value, the new value, the database user and the time for price changes, deletions and refused operations.
- **Reporting.** `v_daily_sales`, `v_top_items`, `v_low_stock` and `v_audit_recent` feed the dashboard; the manager reads SQL, not a spreadsheet.

## 3. Data source

| Item | Detail |
| --- | --- |
| Dataset | Anonymous Transactional Dataset, version 2 |
| Authors | Engel, Gaol, Kurniawan & Budiharto (2026), Mendeley Data |
| What it is | Real point-of-sale receipts from a food-and-beverage business with three outlets, 2 January – 30 September 2025: 53,820 receipts, 96 products, 3 payment methods, 11 % tax |
| Licence | CC BY 4.0, reuse with attribution |
| Personal data | None. No customer name, phone or card number; only a 0/1 loyalty flag |
| Loaded here | `data/raw/pos_shop001_2025-01-0{2..7}.csv` (550 receipts, 2–7 January 2025) and `data/raw/products_catalog.csv` (96 products) |
| Derived | Recipes, ingredients, stock and staff do not exist in the source; they are clearly labelled sample data (`record_source = DERIVED`) |

The real rows give the system its facts: receipt numbers, timestamps, item names,
quantities, 11 % tax and totals — 13,542,000 in all. Every money figure the database
asserts is checked against them.

## 4. Tables (3NF, 15 tables)

| Table | Holds |
| --- | --- |
| `OUTLET` | the shops |
| `STAFF` | cashiers, baristas, managers |
| `MENU_CATEGORY` | coffee, tea, food, merchandise |
| `MENU_ITEM` | one row per sellable product and variant |
| `PRICE_HISTORY` | every price change, who and why |
| `INGREDIENT` | stock: unit, quantity on hand, reorder level |
| `MENU_ITEM_INGREDIENT` | the recipe, one ingredient per row |
| `PAYMENT_METHOD` | CASH, BCA and anything added later |
| `ORDERS` | receipt header: outlet, staff, time, status, net, tax, total |
| `ORDER_LINE` | one product on one receipt |
| `PAYMENT` | money received against a receipt |
| `STOCK_MOVEMENT` | every ingredient in and out |
| `PROMOTION` | named discount with a validity window |
| `ORDER_PROMOTION` | which discount went on which receipt |
| `AUDIT_LOG` | what changed, who changed it, when |

The raw receipt is one flat row (`ReceiptNumber`, `Items`, `TotalItem`, `NetSales`, `Tax`,
`TotalAmount`, `PaymentMethod`); Phase II splits it into `ORDERS` → `ORDER_LINE` →
`PAYMENT`. Full columns, keys and relationships are in
[`docs/design/data_dictionary.md`](docs/design/data_dictionary.md), and the picture is
[`docs/design/erd.png`](docs/design/erd.png).

## 5. PL/SQL features

| Feature | What it does |
| --- | --- |
| Procedures | `sp_place_order`, `sp_add_order_line`, `sp_record_payment`, `sp_close_order`, `sp_apply_promotion`, `sp_change_price`, `sp_adjust_stock` |
| Functions | `fn_item_price`, `fn_line_total`, `fn_order_tax`, `fn_order_total`, `fn_stock_available`, `fn_daily_revenue`, `fn_payment_balance` |
| Cursors | monthly sales ranking, low-stock list, daily cash-up by method; a `FOR UPDATE` cursor guards stock deduction |
| Package | `pkg_rosts_ops` (spec + body): order, billing, inventory and reporting subprograms |
| Triggers | `trg_line_price`, `trg_line_stock`, `trg_order_totals`, `trg_payment_guard`, `trg_price_audit`, `trg_order_audit` |
| Rules | discount above 20 % needs `MANAGER`; no order closes while the balance is above 0; stock never goes negative |
| Errors | named exceptions with `RAISE_APPLICATION_ERROR` messages the screen shows as written |
| Views | `v_daily_sales`, `v_top_items`, `v_low_stock`, `v_audit_recent` |

## 6. Innovation

The chosen option is a user interface: an Oracle APEX application, the ROSTS Console. A
cashier gets one order screen with product buttons that calls `sp_place_order` and prints
the computed bill, a payment screen that calls `sp_record_payment`, and the manager gets a
dashboard on the four views: revenue per outlet per day, best sellers, payment mix, low
stock and the audit log. The pages only call PL/SQL, so no page can be edited into an
inconsistency. Notes are in [`docs/innovation/innovation.md`](docs/innovation/innovation.md).

## 7. Repository

```text
Queen_29354_restaurent/
├── README.md
├── data/
│   ├── README.md              provenance, licence, subset rule, checksums
│   ├── dataset_card.md        dataset card and quality report
│   └── raw/                   the files as downloaded, never edited
├── docs/
│   ├── research/research_log.md
│   ├── proposal/              proposal.md and proposal.docx
│   ├── presentation/          the 12 Phase 0 slides
│   ├── innovation/            APEX plan
│   ├── business_process/      Phase I diagram and explanation (PDF)
│   └── design/                Phase II normalisation, ERD, data dictionary
├── database/setup/            Phase III scripts 01–05
├── screenshots/               Phase III evidence
└── tools/                     make_proposal_docx.ps1, make_erd.py
```

## 8. Phase 0 — find the data

Research log with six verified sources (two papers, one
official statistic, one existing system, one dataset, one technical reference), a real
openly licensed dataset downloaded to `data/raw/`, a two-page proposal and a twelve-slide
deck. The innovation option (user interface, Oracle APEX) is named here. Phase 0 stops at
the download: it chooses the source, it does not describe or clean it.

## 9. Phase I — business process model

The order-to-payment path, drawn as a diagram with a
written explanation, both in [`docs/business_process/`](docs/business_process). The diagram
is drawn shape by shape and the explanation written by hand, so only the exported PDFs and
the tool link live in the repository. The tool name and the share link still have to be
filled in.

## 10. Phase II — data sourcing, normalisation, logical design

Four deliverables:

- [`data/dataset_card.md`](data/dataset_card.md) — where each file came from, its licence, its format, what one record means, and the quality checks with counts.
- [`docs/design/normalization.md`](docs/design/normalization.md) — UNF → 1NF → 2NF → 3NF on real receipts, the dependency removed at each split, and the field-by-field mapping.
- [`docs/design/erd.png`](docs/design/erd.png) — the fifteen entities in crow's-foot notation.
- [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md) — every column, key, relationship and business rule.

What the 550 receipts showed: 638 item lines (462 receipts with one product, 88 with two),
94 distinct names that all resolve to the 96-product catalogue, and 16 zero-value loyalty
receipts that are loaded rather than deleted. 534 of the 550 reconcile to the catalogue to
the rupiah; the 16 that do not are those loyalty rows. Line prices are not in the file, so
`ORDER_LINE.unit_price` comes from `MENU_ITEM` at sale time. Nothing was cleaned in place —
every defect is written down for the load.

## 11. Phase III — the pluggable database

Five numbered scripts in [`database/setup/`](database/setup), each with a header naming the
student, ID, group and project:

| Script | Does |
| --- | --- |
| `01_create_pdb.sql` | creates `grpc_29354_queen_rosts_db`, opens it and saves its state |
| `02_create_user.sql` | creates `queen_admin` and grants it `DBA` inside the PDB |
| `03_tablespaces.sql` | creates `rosts_data`, `rosts_idx`, `rosts_temp` and makes them the admin user's defaults |
| `04_archive_log.sql` | reports the archive log mode and explains why it is a CDB setting, not a PDB one |
| `05_verify.sql` | sets the EM Express port (5554) and proves each item with queries |

Archive logging is shown but not switched on the lab server: it needs `SYSDBA`, the CDB
mounted, and a restart of the whole container database, so the four statements are in the
script as comments for a local installation only. Screenshots go in `screenshots/`.

## 12. Phase IV — tables, data loading and validation

The logical design from Phase II is now fifteen Oracle tables, and the receipts are in them.

- [`docs/design/erd.png`](docs/design/erd.png) — the physical ERD, generated by
  [`tools/make_physical_erd.py`](tools/make_physical_erd.py): every column with its Oracle type,
  the PK/FK/UQ columns marked, the check-constrained columns tagged CK, and the delete rule printed
  on every relationship. The Phase II logical diagram stays as
  [`erd_logical.png`](docs/design/erd_logical.png).
- [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md) — sections 6 to 11 are new: the
  type and the reason for every column, the 3NF note per table, the foreign-key decision table, the
  indexes and the views.
- [`database/ddl/`](database/ddl) — `01_create_tables.sql`, `02_constraints.sql`, `03_indexes.sql`,
  `04_views.sql`.
- [`database/dml/`](database/dml) — `05_staging_load.sql`, `06_clean.sql`, `07_load_tables.sql`.
- [`database/tests/`](database/tests) — `08_constraint_tests.sql`, `09_cascade_tests.sql`,
  `10_validation.sql`.
- [`queries/`](queries) — joins, GROUP BY, subqueries, the six views, and the before/after execution
  plan.

What the tables hold: 1 outlet, 5 staff, 6 sections, 96 products, 96 price seeds, 12 ingredients,
300 recipe lines, 3 payment methods, 550 receipts, 638 lines, 550 payments and 16 loyalty
redemptions. All three delete rules Oracle supports are used — `CASCADE` four times, `SET NULL`
twice, `NO ACTION` nine times — and the two rules that would break the project's data (a payment
of zero, a product priced at zero) are allowed on purpose, with the reason written beside them.

The screenshots for Task 3 to Task 6 still have to be taken on the lab machine: the constraint
status list, the rejected inserts, the three delete demonstrations, the row counts, the six views
and the two execution plans. Each script prints exactly what to capture.

## References

Engel, M. M., Gaol, F. L., Kurniawan, A., & Budiharto, W. (2026). *Anonymous transactional
dataset* (Version 2) [Data set]. Mendeley Data. https://doi.org/10.17632/kcgf45y24m.2

Memis Kocaman, E. (2021). Operational effects of using restaurant management system: An
assessment according to business features. *International Journal of Gastronomy and Food
Science, 25*, 100408. https://doi.org/10.1016/j.ijgfs.2021.100408

National Institute of Statistics of Rwanda. (2024). *Establishment Census 2023*.
https://statistics.gov.rw/data-sources/censuses/Establishment-Census/establishment-census-2023

Oracle. (2026a). *CREATE TRIGGER statement* (Oracle Database 19c PL/SQL Language
Reference). https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/CREATE-TRIGGER-statement.html

Oracle. (2026b). *Oracle Simphony restaurant POS system*.
https://www.oracle.com/food-beverage/restaurant-pos-systems/

Zamora Saltos, C. E., & Rodríguez Borges, C. G. (2024). Design of an inventory management
system for a Manabita restaurant. *InGenio, 7*(2).
https://doi.org/10.18779/ingenio.v7i2.808
