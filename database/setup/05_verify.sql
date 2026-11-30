-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase III, Task 5 - EM Express port, and Task 6 - verification
-- Run from the CDB root:  sqlplus / as sysdba  then  @05_verify.sql

SET SERVEROUTPUT ON
SET LINESIZE 160

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- Task 5: EM Express port 5554 (55 + last two digits of 29354).
EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5554);
GRANT EM_EXPRESS_ALL TO queen_admin;

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       DBMS_XDB_CONFIG.GETHTTPSPORT()     AS https_port
FROM   dual;

-- Then open https://localhost:5554/em, log in as queen_admin, and screenshot
-- the tablespaces page.

-- Task 6: proof of each item.
COLUMN name FORMAT A30
SELECT name, open_mode FROM v$pdbs WHERE name = 'GRPC_29354_QUEEN_ROSTS_DB';

COLUMN username FORMAT A14
COLUMN default_tablespace FORMAT A18
COLUMN temporary_tablespace FORMAT A20
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'QUEEN_ADMIN';

COLUMN tablespace_name FORMAT A16
SELECT t.tablespace_name,
       ROUND(d.bytes / 1024 / 1024)       AS size_mb,
       d.autoextensible,
       ROUND(d.next_extent / 1024 / 1024) AS next_mb,
       ROUND(d.maxbytes / 1024 / 1024)    AS max_mb
FROM   dba_tablespaces t
JOIN   dba_data_files d ON d.tablespace_name = t.tablespace_name
WHERE  t.tablespace_name IN ('ROSTS_DATA', 'ROSTS_IDX')
ORDER  BY t.tablespace_name;

SELECT t.tablespace_name,
       ROUND(f.bytes / 1024 / 1024)       AS size_mb,
       f.autoextensible,
       ROUND(f.next_extent / 1024 / 1024) AS next_mb,
       ROUND(f.maxbytes / 1024 / 1024)    AS max_mb
FROM   dba_tablespaces t
JOIN   dba_temp_files f ON f.tablespace_name = t.tablespace_name
WHERE  t.tablespace_name = 'ROSTS_TEMP';

COLUMN log_mode FORMAT A14
SELECT name, log_mode FROM v$database;
ARCHIVE LOG LIST;
