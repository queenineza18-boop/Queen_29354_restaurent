-- ============================================================================
-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- File       : database/setup/06_em_express.sql
-- Task       : Phase III, Task 5 - Enterprise Manager Express HTTPS port
--
-- Run from the CDB root as SYSDBA:
--     sqlplus / as sysdba
--     @06_em_express.sql
--
-- The port is 55xx, with xx = the last two digits of the student ID:
-- 29354 -> 54 -> 5554.
-- ============================================================================

SET SERVEROUTPUT ON

PROMPT === 1. Move into our PDB ==========================================
ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

PROMPT === 2. Set the HTTPS port for EM Express ==========================
-- Must be done inside the PDB: each PDB has its own EM Express port.
EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5554);

-- EM Express needs to be reachable by the admin user.
GRANT EM_EXPRESS_ALL TO queen_admin;

PROMPT === 3. Confirm the port ==========================================
COLUMN pdb FORMAT A32
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       DBMS_XDB_CONFIG.GETHTTPSPORT()     AS https_port
FROM   dual;

PROMPT === 4. Open EM Express and collect the evidence ==================
-- 1. On the database server, open https://localhost:5554/em
-- 2. Log in as user QUEEN_ADMIN with the password queen,
--    container name grpc_29354_queen_rosts_db.
-- 3. Screenshot the login landing page (shows the PDB name and user), then
--    Storage > Tablespaces, showing ROSTS_DATA, ROSTS_IDX and ROSTS_TEMP.
-- 4. Save them in screenshots/ with a name that starts with the date, for
--    example screenshots/2026-11-30_em_express_tablespaces.png.
--
-- If your Oracle version has no EM Express, use SQL Developer > View > DBA,
-- connect as queen_admin to the PDB, and show the same three things.
