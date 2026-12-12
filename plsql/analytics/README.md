# Analytics - window functions

One file per analysis. Each file starts with the business question it
answers, the query, and a short note on the result and the decision the
result supports.

| File | Business question |
|---|---|
| `01_daily_sales_rank.sql` | Which days rank highest by gross sales? |
| `02_running_total.sql` | What is the running total of sales during the week? |
| `03_item_rank_by_category.sql` | How does each item rank inside its category? |
| `04_order_vs_previous.sql` | How does each order compare with the previous order of the same day? |
| `05_top_items_per_week.sql` | Which items are in the top three each week? |

Required functions: `RANK`, `DENSE_RANK`, `ROW_NUMBER`, `LAG`/`LEAD`,
`SUM ... OVER`.
