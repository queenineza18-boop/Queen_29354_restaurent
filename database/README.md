# Database — Phase III (PDB creation)

This folder holds the database-side work for the capstone. Phase III builds the
Oracle pluggable database that the ROSTS tables will later live in; nothing
here creates tables yet.

| Item | Value |
| --- | --- |
| CDB-side user | `SYS` (SYSDBA) |
| PDB name | `grpc_29354_queen_rosts_db` (25 characters) |
| PDB admin user | `queen_admin` / `queen` (lab convention only) |
| Tablespaces | `rosts_data` (100M → 1G), `rosts_idx` (50M → 500M), `rosts_temp` (50M → 500M) |
| EM Express | `https://localhost:5554/em` (55 + last two digits of ID 29354) |

## Run order

Run the scripts in order on the machine that hosts the container database:

```text
sqlplus / as sysdba
@database/setup/01_create_pdb.sql
@database/setup/02_create_user.sql
@database/setup/03_tablespaces.sql
@database/setup/04_archive_log.sql
@database/setup/05_verify.sql
@database/setup/06_em_express.sql
```

Before running 01, edit the two paths at the top (`seed_path`, `pdb_path`) so
they match your own installation. If your CDB uses Oracle Managed Files, delete
those two lines and the `FILE_NAME_CONVERT` clause and let Oracle place the
files.

Scripts 02, 03, 05 and 06 switch into the PDB themselves with
`ALTER SESSION SET CONTAINER`, so they can all be started from the CDB root.

## Archive logging

`04_archive_log.sql` only reports the current mode and explains why the setting
is a CDB decision. The four statements that switch the whole CDB into
ARCHIVELOG mode are in the script but commented out: they restart the entire
container database, so they belong on a local installation, not on the shared
lab server. Uncomment them only if you ran that step locally.

## Evidence

`screenshots/` holds the EM Express pages and query output required by the
brief. See `screenshots/README.md` for the list of what to capture. Every
screenshot should show the PDB name, and the date and time where possible.
