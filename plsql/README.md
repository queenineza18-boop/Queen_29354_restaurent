# Phase V - PL/SQL Development

Owner: Queen Ineza (Student ID 29354, Group C) - ROSTS
Project: Restaurant Order and Sales Tracking System
PDB: `grpc_29354_queen_rosts_db`

This folder holds the business logic of the ROSTS system. Each object is one
script, numbered in the order it must be run.

## Folder map

| Folder | Content |
|---|---|
| `procedures/` | 3-5 procedures with IN, OUT and IN OUT parameters |
| `functions/` | 3-5 calculation, validation and lookup functions |
| `packages/` | One package (spec + body) that groups related subprograms |
| `analytics/` | Window-function queries, each with its business question |
| `triggers/` | Phase VI triggers and the weekday/holiday function |

## Design answers

The eight design questions of Phase V will be answered in
`docs/design/plsql_design.md`, file by file, before the code is written:

1. Which business problem does each subprogram solve, and why does the logic
   live in the database?
2. How does the code survive a change in column type or size (`%TYPE`)?
3. Which values may change later (tax rate, loyalty rate) and where are they
   stored?
4. Which Oracle errors can each subprogram raise, and what does the user see?
5. Where does `COMMIT` happen: in the procedure or in the caller?
6. What does each window-function result tell the business?
7. How do we prove that every object compiled without errors?
8. What naming convention is used, and why does it matter?

## Naming convention

| Object | Prefix | Example |
|---|---|---|
| Procedure | `p_` | `p_record_sale` |
| Function | `f_` | `f_calc_bill_total` |
| Package | `pkg_` | `pkg_rosts_sales` |
| Trigger | `trg_` | `trg_orders_weekday_guard` |
| Cursor | `c_` | `c_open_orders` |
| Parameter | `p_` | `p_order_id` |
| Local variable | `v_` | `v_total` |
| Exception | `e_` | `e_order_closed` |

## Run order

1. `procedures/01_*` ... `procedures/05_*`
2. `functions/01_*` ... `functions/05_*`
3. `packages/01_pkg_rosts_sales_spec.sql`
4. `packages/02_pkg_rosts_sales_body.sql`
5. `analytics/01_*` ... `analytics/05_*`

The test scripts in [`tests/`](../tests/) call these objects and record the
result of every call.
