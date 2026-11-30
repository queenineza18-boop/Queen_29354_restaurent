-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase III, Task 2 - create the PDB admin user
-- Run from the CDB root:  sqlplus / as sysdba  then  @02_create_user.sql

SET SERVEROUTPUT ON

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- firstname_admin / firstname, as the exam asks. Lab password only.
CREATE USER queen_admin IDENTIFIED BY queen;
GRANT DBA TO queen_admin;

-- The default tablespace is set in 03, once the tablespaces exist.
COLUMN username FORMAT A14
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'QUEEN_ADMIN';

SELECT granted_role FROM dba_role_privs WHERE grantee = 'QUEEN_ADMIN';

-- Evidence for Task 2: connect as the new user and screenshot it.
--   CONNECT queen_admin/queen@localhost:1521/grpc_29354_queen_rosts_db
--   SELECT SYS_CONTEXT('USERENV','CON_NAME') pdb,
--          SYS_CONTEXT('USERENV','SESSION_USER') usr FROM dual;
