# Procedures

One script per procedure, numbered in run order. Every script starts with
the comment header (name, student ID, group, project).

Planned procedures:

| File | Task it changes | Parameters |
|---|---|---|
| `01_p_create_order.sql` | Opens a new order for a table and staff member | IN |
| `02_p_add_order_line.sql` | Adds an item to an open order and recalculates the line | IN, IN OUT |
| `03_p_record_payment.sql` | Records a payment and closes the order | IN, OUT |
| `04_p_restock_item.sql` | Adds purchased stock to `STOCK` | IN, OUT |
| `05_p_apply_promo.sql` | Applies a promotion to an order | IN, IN OUT |

Rules:

- `COMMIT` stays in the calling program, not inside the procedure.
- Every procedure has an exception block that turns Oracle errors into a
  message a user can read.
