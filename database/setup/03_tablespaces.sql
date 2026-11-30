-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase III, Task 3 - tablespaces and the admin user's defaults
-- Run from the CDB root:  sqlplus / as sysdba  then  @03_tablespaces.sql

SET SERVEROUTPUT ON

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

CREATE TABLESPACE rosts_data
  DATAFILE SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE rosts_idx
  DATAFILE SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

CREATE TEMPORARY TABLESPACE rosts_temp
  TEMPFILE SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

ALTER USER queen_admin
  DEFAULT TABLESPACE rosts_data
  TEMPORARY TABLESPACE rosts_temp
  QUOTA UNLIMITED ON rosts_data
  QUOTA UNLIMITED ON rosts_idx;

-- Evidence: size, autoextend and maximum size of each tablespace.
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

COLUMN default_tablespace FORMAT A18
COLUMN temporary_tablespace FORMAT A20
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'QUEEN_ADMIN';
