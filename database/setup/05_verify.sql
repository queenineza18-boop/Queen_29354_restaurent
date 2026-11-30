-- ============================================================================
-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- File       : database/setup/05_verify.sql
-- Task       : Phase III, Task 6 - verification queries and evidence
--
-- Run from the CDB root as SYSDBA:
--     sqlplus / as sysdba
--     @05_verify.sql
--
-- To keep text evidence instead of a screenshot, add
--     SPOOL 05_verify_output.txt
-- before the first PROMPT and
--     SPOOL OFF
-- after the last query.
-- ============================================================================

SET SERVEROUTPUT ON
SET LINESIZE 190
SET PAGESIZE 100
COLUMN pdb_name FORMAT A32
COLUMN open_mode FORMAT A12
COLUMN tablespace_name FORMAT A16
COLUMN default_tablespace FORMAT A18
COLUMN temporary_tablespace FORMAT A20
COLUMN username FORMAT A14
COLUMN name FORMAT A12
COLUMN log_mode FORMAT A14

PROMPT ==================================================================
PROMPT  1. The PDB exists and is open
PROMPT ==================================================================
SELECT p.name AS pdb_name, p.open_mode, p.restricted, c.open_mode AS container_mode
FROM   v$pdbs p
JOIN   v$containers c ON c.con_id = p.con_id
WHERE  p.name = 'GRPC_29354_QUEEN_ROSTS_DB';

SELECT name, open_mode, restricted FROM v$pdbs ORDER BY con_id;

PROMPT ==================================================================
PROMPT  2. The admin user's default and temporary tablespaces
PROMPT ==================================================================
SELECT username, account_status, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'QUEEN_ADMIN';

PROMPT ==================================================================
PROMPT  3. Each tablespace: size, autoextend setting and maximum size
PROMPT ==================================================================
SELECT t.tablespace_name,
       t.contents,
       ROUND(d.bytes / 1024 / 1024)       AS size_mb,
       d.autoextensible,
       ROUND(d.next_extent / 1024 / 1024) AS next_mb,
       ROUND(d.maxbytes / 1024 / 1024)    AS max_mb
FROM   dba_tablespaces t
JOIN   dba_data_files d ON d.tablespace_name = t.tablespace_name
WHERE  t.tablespace_name IN ('ROSTS_DATA', 'ROSTS_IDX')
ORDER  BY t.tablespace_name;

SELECT t.tablespace_name,
       t.contents,
       ROUND(f.bytes / 1024 / 1024)       AS size_mb,
       f.autoextensible,
       ROUND(f.next_extent / 1024 / 1024) AS next_mb,
       ROUND(f.maxbytes / 1024 / 1024)    AS max_mb
FROM   dba_tablespaces t
JOIN   dba_temp_files f ON f.tablespace_name = t.tablespace_name
WHERE  t.tablespace_name = 'ROSTS_TEMP';

PROMPT ==================================================================
PROMPT  4. DBA role held by the admin user
PROMPT ==================================================================
SELECT grantee, granted_role, admin_option
FROM   dba_role_privs
WHERE  grantee = 'QUEEN_ADMIN';

PROMPT ==================================================================
PROMPT  5. Archive log mode of the database
PROMPT ==================================================================
SELECT name, log_mode, open_mode, database_role FROM v$database;

ARCHIVE LOG LIST;

PROMPT ==================================================================
PROMPT  6. One-line summary of the graded items
PROMPT ==================================================================
SELECT 'PDB open' AS check_name,
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS result
FROM   v$pdbs
WHERE  name = 'GRPC_29354_QUEEN_ROSTS_DB'
AND    open_mode = 'READ WRITE'
UNION ALL
SELECT 'Admin user exists',
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END
FROM   dba_users
WHERE  username = 'QUEEN_ADMIN'
UNION ALL
SELECT 'DBA role granted',
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END
FROM   dba_role_privs
WHERE  grantee = 'QUEEN_ADMIN' AND granted_role = 'DBA'
UNION ALL
SELECT 'Default tablespace is ROSTS_DATA',
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END
FROM   dba_users
WHERE  username = 'QUEEN_ADMIN' AND default_tablespace = 'ROSTS_DATA'
UNION ALL
SELECT 'Temp tablespace is ROSTS_TEMP',
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END
FROM   dba_users
WHERE  username = 'QUEEN_ADMIN' AND temporary_tablespace = 'ROSTS_TEMP'
UNION ALL
SELECT 'Three ROSTS tablespaces',
       CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END
FROM   dba_tablespaces
WHERE  tablespace_name IN ('ROSTS_DATA', 'ROSTS_IDX', 'ROSTS_TEMP');
