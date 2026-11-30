-- ============================================================================
-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- File       : database/setup/04_archive_log.sql
-- Task       : Phase III, Task 4 - archive logging
--
-- Run from the CDB root as SYSDBA:
--     sqlplus / as sysdba
--     @04_archive_log.sql
-- ============================================================================

SET SERVEROUTPUT ON

PROMPT === 1. Current archive log mode ===================================
COLUMN name FORMAT A12
COLUMN log_mode FORMAT A14
SELECT name, log_mode, open_mode FROM v$database;

ARCHIVE LOG LIST;

PROMPT === 2. Why this cannot be done for one PDB =======================
-- Archive logging belongs to the container database, not to a pluggable
-- database. The redo stream that has to be archived is written by the CDB
-- instance itself, and v$database (LOG_MODE) is one row for the whole CDB:
-- every PDB shares those redo threads and that one set of online redo logs.
-- Switching the mode also has to happen while the CDB is MOUNTED, and that
-- stops every PDB, so there is no per-PDB switch to flip. A PDB can only be
-- opened in a mode that follows the CDB; it cannot have ARCHIVELOG on while
-- the CDB it lives in is in NOARCHIVELOG.
-- ----------------------------------------------------------------------

PROMPT === 3. Enabling it - local installation only =====================
-- WARNING: these four statements shut down and restart the WHOLE container
-- database, including every PDB in it.
--   * Do NOT run them on the shared lab server.
--   * Run them only on your own local Oracle installation, from SYSDBA,
--     with the CDB in MOUNT state.
-- Uncomment the block below before you submit if you ran it locally; leave
-- it commented out if your evidence comes from the lab server.
--
-- SHUTDOWN IMMEDIATE;
-- STARTUP MOUNT;
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;
--
-- ARCHIVE LOG LIST;
-- SELECT name, log_mode FROM v$database;
--
-- Optional: choose where the archived logs go before opening, for example
-- ALTER SYSTEM SET db_recovery_file_dest_size = 2G SCOPE = BOTH;
-- ALTER SYSTEM SET db_recovery_file_dest = '/opt/oracle/fast_recovery_area' SCOPE = BOTH;
