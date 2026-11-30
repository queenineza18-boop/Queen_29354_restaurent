-- ============================================================================
-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- File       : database/setup/02_create_user.sql
-- Task       : Phase III, Task 2 - create the PDB admin user
--
-- Run from the CDB root as SYSDBA (the script switches into the PDB):
--     sqlplus / as sysdba
--     @02_create_user.sql
-- ============================================================================

SET SERVEROUTPUT ON

PROMPT === 1. Move into our PDB ==========================================
ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

COLUMN con_name FORMAT A30
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS con_name FROM dual;

PROMPT === 2. Create the admin user ======================================
-- firstname_admin / firstname, as the exam asks. Lab-only password.
-- No DEFAULT TABLESPACE here: ROSTS_DATA does not exist until script 03,
-- which also makes it this user's default tablespace.
CREATE USER queen_admin IDENTIFIED BY queen;

PROMPT === 3. Grant the DBA role inside this PDB =========================
GRANT DBA TO queen_admin;

PROMPT === 4. Verify the user and its role ===============================
COLUMN username FORMAT A14
COLUMN granted_role FORMAT A12
SELECT username, account_status, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'QUEEN_ADMIN';

SELECT granted_role, admin_option
FROM   dba_role_privs
WHERE  grantee = 'QUEEN_ADMIN';

PROMPT === 5. Connect as queen_admin and confirm the connection ==========
-- Press Enter is not enough here: type the CONNECT line yourself, with your
-- own host and service name, then run the two queries below it.
--
--   CONNECT queen_admin/queen@localhost:1521/grpc_29354_queen_rosts_db
--   SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb,
--          SYS_CONTEXT('USERENV','SESSION_USER') AS logged_in_as FROM dual;
--   SELECT * FROM session_roles WHERE role = 'DBA';
--
-- Take a screenshot of that CONNECT line and its output for the submission.
