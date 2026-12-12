# Functions

One script per function, numbered in run order.

Planned functions:

| File | What it returns | Used by |
|---|---|---|
| `01_f_calc_bill_total.sql` | Order subtotal, tax and grand total | `p_record_payment` |
| `02_f_is_business_day.sql` | TRUE when today is a weekday and not a holiday | Phase VI triggers |
| `03_f_menu_price.sql` | Current selling price of a menu item | `p_add_order_line` |
| `04_f_loyalty_points.sql` | Loyalty points earned by an order | Payment screen |
| `05_f_stock_on_hand.sql` | Quantity in stock for one product | Stock report |

Rules:

- Functions must be deterministic where possible and must not commit.
- A function that raises an error must return a clear message to the caller.
