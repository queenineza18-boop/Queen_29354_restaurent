# Screenshots - evidence for Phases IV to VII

Every screenshot is proof that the work really ran. Nothing here is a
mock-up.

PDB name: `grpc_29354_queen_rosts_db`
User: `queen_admin`

## Rule for every screenshot

Start each worksheet with this line, so the PDB name shows in the result:

```sql
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb FROM dual;
```

Keep the SQL you ran visible above the result grid, and keep the whole SQL
Developer window (connection name and time) in the picture.

## File names

Use lower case, no spaces:

```
<phase>_<number>_<short_description>.png
```

Example: `p4_08_dup_pk_ora00001.png`

Put each file in its phase folder: `phase4/`, `phase5/`, `phase6/`, `phase7/`.

## Phase IV - tables and data loading

| File | What it must show |
|---|---|
| `p4_01_pdb_name.png` | PDB name from the query above |
| `p4_02_table_list.png` | The 8 tables of the schema |
| `p4_03_constraints.png` | `user_constraints` list with `pk_`, `fk_`, `uq_`, `ck_` names |
| `p4_04_constraints_check.png` | Row count with `status <> 'ENABLED'` and `validated <> 'VALIDATED'` = 0 |
| `p4_05_indexes.png` | `user_indexes` and `user_ind_columns`, composite and function-based |
| `p4_06_load_counts.png` | 550 receipts, 638 lines, 96 products, 6 categories |
| `p4_07_views.png` | The 3 views with results |
| `p4_08_view_read_only.png` | `ORA-42399` on the read-only view |
| `p4_09_view_check_option.png` | `ORA-01402` on the `WITH CHECK OPTION` view |
| `p4_10_test_dup_pk.png` | `ORA-00001` from `database/tests/08` |
| `p4_11_test_fk.png` | `ORA-02291` from `database/tests/08` |
| `p4_12_test_not_null.png` | `ORA-01400` from `database/tests/08` |
| `p4_13_test_check.png` | `ORA-02290` from `database/tests/08` |
| `p4_14_cascade.png` | CASCADE delete before and after |
| `p4_15_set_null.png` | `SET NULL` effect before and after |
| `p4_16_no_action.png` | `NO ACTION` rejection |
| `p4_17_totals.png` | 13,542,000 RWF gross and the payment split |
| `p4_18_execution_plan.png` | `TABLE ACCESS FULL` against `INDEX RANGE SCAN` |

## Phase V - PL/SQL

| File | What it must show |
|---|---|
| `p5_01_compile_objects.png` | `user_objects` with `status = 'VALID'` for every object |
| `p5_02_procedure_ok.png` | A procedure run with normal input |
| `p5_03_procedure_out.png` | OUT and IN OUT parameter values printed |
| `p5_04_function_ok.png` | A function returning the expected value |
| `p5_05_package.png` | Package spec and body compiled |
| `p5_06_cursor.png` | Explicit cursor and `BULK COLLECT` output |
| `p5_07_window_rank.png` | Ranking query result |
| `p5_08_window_running.png` | Running total query result |
| `p5_09_error_message.png` | A user-defined exception with its message |
| `p5_10_rollback.png` | Proof that a failed transaction left the data unchanged |

## Phase VI - rules, auditing and performance

| File | What it must show |
|---|---|
| `p6_01_weekday_insert_denied.png` | INSERT on a weekday denied with a clear message |
| `p6_02_weekday_update_denied.png` | UPDATE denied |
| `p6_03_weekday_delete_denied.png` | DELETE denied |
| `p6_04_weekend_allowed.png` | INSERT on a weekend allowed |
| `p6_05_holiday_denied.png` | INSERT on a holiday denied |
| `p6_06_audit_log.png` | Audit rows with user, date, table, operation, ALLOWED/DENIED |
| `p6_07_compound_trigger.png` | Compound trigger in action |
| `p6_08_tkprof_a.png` | TKPROF output, transaction A |
| `p6_09_tkprof_b.png` | TKPROF output, transaction B |
| `p6_10_sql_injection.png` | Injection attempt that fails |
| `p6_11_privilege_denied.png` | A user without privileges blocked |

## Phase VII - final evidence

| File | What it must show |
|---|---|
| `p7_01_readme.png` | The rendered README on GitHub |
| `p7_02_erd.png` | The ERD from `docs/design/erd.png` |
| `p7_03_pdb_connect.png` | Connection to the PDB and its name |
| `p7_04_innovation_live.png` | The innovation tool reading live data |
| `p7_05_innovation_denied.png` | The tool cannot bypass the trigger |
| `p7_06_pipeline.png` | The data pipeline diagram |
| `p7_07_security_demo.png` | Denied action plus the audit row in one view |

## How to send the pictures

Upload them in the chat, or drop them in the `screenshots/` folders on
GitHub. Keep the names from the tables above.
