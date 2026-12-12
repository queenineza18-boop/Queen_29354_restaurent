# Package

| File | Content |
|---|---|
| `01_pkg_rosts_sales_spec.sql` | Public procedures and functions |
| `02_pkg_rosts_sales_body.sql` | Implementation plus private helper subprograms |

Planned public interface: `record_sale`, `close_order`, `order_summary`.
Private helper (not in the spec): the bill recalculation used by both
`record_sale` and `close_order`.

Run the spec before the body.
