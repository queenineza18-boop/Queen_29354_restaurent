# Data pipeline

`data_pipeline.png` - one diagram drawn in draw.io, Lucidchart or Canva.

It must show these eight stages:

1. Data source - raw POS CSV files in `data/raw/`, licence and size
2. Quality check and design - issues counted in the dataset card, UNF to 3NF,
   ERD and data dictionary
3. Database - PDB `grpc_29354_queen_rosts_db`, user `queen_admin`,
   tablespaces `rosts_data`, `rosts_idx`, `rosts_temp`
4. Cleaning and loading - how raw values were converted and loaded
5. Business logic - procedures, functions, package, cursors, window functions
6. Rules, security and auditing - triggers and the audit log
7. Innovation - the connected tool and what it reads or calls
8. Final results - reports, dashboards or alerts the user sees

The same diagram goes on slide 9 of the presentation.
