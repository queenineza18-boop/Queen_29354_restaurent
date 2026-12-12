# Tests

Test scripts and their recorded results for Phase V and Phase VI.

| File | What it tests |
|---|---|
| `01_procedure_tests.sql` | Normal, edge and invalid input for every procedure |
| `02_function_tests.sql` | Normal, edge and invalid input for every function |
| `03_package_tests.sql` | Public and private package members |
| `04_transaction_tests.sql` | COMMIT, ROLLBACK and SAVEPOINT behaviour |
| `05_trigger_tests.sql` | Weekday, weekend and holiday rules |
| `results/` | Saved output of every test run |

Every test states the input, the expected result and the actual result, so a
reader can compare them side by side.

The Phase IV tests stay in [`database/tests/`](../database/tests/).
