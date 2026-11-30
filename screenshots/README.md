# Screenshots — Phase III evidence

The brief asks for screenshots that show your own PDB and your own user, with a
date and time where possible. The scripts in `database/setup/` produce the text
these screenshots are taken from; nothing here is generated automatically.

| File name (suggested) | What it must show |
| --- | --- |
| `01_pdb_created.png` | Output of `01_create_pdb.sql` step 5: `GRPC_29354_QUEEN_ROSTS_DB` with `READ WRITE` |
| `02_user_connected.png` | The `CONNECT queen_admin/...` line and `SELECT SYS_CONTEXT('USERENV','CON_NAME')` answering with the PDB name and `QUEEN_ADMIN` |
| `03_em_express_login.png` | EM Express at `https://localhost:5554/em`, logged in as `QUEEN_ADMIN`, PDB name visible |
| `04_em_express_tablespaces.png` | EM Express Storage > Tablespaces: `ROSTS_DATA`, `ROSTS_IDX`, `ROSTS_TEMP` with sizes |
| `05_verify_output.png` | Output of `05_verify.sql`, including the PASS/FAIL summary block |
| `06_archive_log_mode.png` | Output of `ARCHIVE LOG LIST` (and of the local ARCHIVELOG switch, only if you ran it locally) |

If you capture text instead of images, spool `05_verify.sql` to
`05_verify_output.txt` and keep it in this folder — the brief accepts spooled
output.
