-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase III, Task 4 - archive logging
-- Run from the CDB root:  sqlplus / as sysdba  then  @04_archive_log.sql

SET SERVEROUTPUT ON

SELECT name, log_mode FROM v$database;
ARCHIVE LOG LIST;

-- Why this cannot be set for one PDB:
-- Archive logging is a property of the whole container database. The redo
-- that has to be archived is written by the CDB instance, and every PDB
-- shares those redo threads and online redo logs; v$database has one row for
-- all of them. The switch also has to be made while the CDB is MOUNTED, which
-- closes every PDB, so there is no setting a single PDB can carry on its own.

-- Local installation only: this restarts the whole CDB.
-- Do NOT run it on the shared lab server. Uncomment only if you ran it at home.
--
-- SHUTDOWN IMMEDIATE;
-- STARTUP MOUNT;
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;
-- ARCHIVE LOG LIST;
