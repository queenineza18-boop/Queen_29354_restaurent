-- ============================================================================
-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- File       : database/setup/01_create_pdb.sql
-- Task       : Phase III, Task 1 - create the pluggable database
--
-- Run from the CDB root as SYSDBA, on the machine that hosts the CDB:
--     sqlplus / as sysdba
--     @01_create_pdb.sql
--
-- Edit the two paths below before you run this. They must match your own
-- installation; the values here are the usual Oracle Free / 19c layout.
-- ============================================================================

SET SERVEROUTPUT ON
SET ECHO OFF

-- The PDB name follows the exam pattern:
-- GroupName_StudentID_FirstName_ProjectName_DB  (25 characters, <= 30)
DEFINE pdb_name  = grpc_29354_queen_rosts_db

-- Where the seed files are and where the new PDB's files will be copied.
-- Change these to your own ORACLE_BASE if your installation is different.
DEFINE seed_path = /opt/oracle/oradata/FREE/pdbseed
DEFINE pdb_path  = /opt/oracle/oradata/FREE/grpc_29354_queen_rosts_db

PROMPT === 1. Confirm we are in the CDB root ==============================
COLUMN name FORMAT A12
COLUMN cdb  FORMAT A4
SELECT name, cdb FROM v$database;

COLUMN con_name FORMAT A12
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS con_name FROM dual;

PROMPT === 2. Make sure the name is free (expect 0) =======================
SELECT COUNT(*) AS existing_pdb
FROM   v$pdbs
WHERE  name = UPPER('&pdb_name');

PROMPT === 3. Create the PDB ============================================
-- If your CDB uses Oracle Managed Files (DB_CREATE_FILE_DEST is set), drop
-- the FILE_NAME_CONVERT line and the two DEFINEs above; Oracle will place
-- the files itself.
CREATE PLUGGABLE DATABASE &pdb_name
  FILE_NAME_CONVERT = ('&seed_path', '&pdb_path')
  STORAGE (MAXSIZE 2G);

PROMPT === 4. Open it and save the open state ============================
ALTER PLUGGABLE DATABASE &pdb_name OPEN;
ALTER PLUGGABLE DATABASE &pdb_name SAVE STATE;

PROMPT === 5. Verify: the row must show READ WRITE and be saved ==========
COLUMN name FORMAT A30
COLUMN open_mode FORMAT A12
SELECT name, open_mode, restricted
FROM   v$pdbs
WHERE  name = UPPER('&pdb_name');

SELECT con_name, open_mode
FROM   v$containers
WHERE  name = UPPER('&pdb_name');

-- Evidence for the submission: take a screenshot of the output above, or
-- spool it with:  SPOOL 05_verify_pdb.txt
