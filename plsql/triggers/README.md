# Phase VI - Triggers

| File | Purpose |
|---|---|
| `01_holidays_table.sql` | `HOLIDAYS` table with the public holidays to enforce |
| `02_audit_log.sql` | Audit log table and sequence |
| `03_f_is_business_day.sql` | Weekday/holiday check function |
| `04_trg_orders_guard.sql` | Simple trigger that blocks forbidden DML on `ORDERS` |
| `05_trg_order_line_guard.sql` | Simple trigger on `ORDER_LINE` |
| `06_trg_staff_compound.sql` | Compound trigger that logs every attempt |

Rule: employees cannot INSERT, UPDATE or DELETE on Monday to Friday, or on a
public holiday of the upcoming month. Every attempt - allowed or denied - is
written to the audit log with user, date, time, table, operation and result.

A denied action must still leave its audit row behind, so the log write
happens in an autonomous transaction.
