-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase III, Task 1 - create the PDB
-- Run from the CDB root:  sqlplus / as sysdba  then  @01_create_pdb.sql

SET SERVEROUTPUT ON
SET ECHO OFF

-- Change these two paths to match your installation.
-- If you use Oracle Managed Files, delete them and the FILE_NAME_CONVERT line.
DEFINE seed_path = /opt/oracle/oradata/FREE/pdbseed
DEFINE pdb_path  = /opt/oracle/oradata/FREE/grpc_29354_queen_rosts_db

SELECT name, cdb FROM v$database;

CREATE PLUGGABLE DATABASE grpc_29354_queen_rosts_db
  FILE_NAME_CONVERT = ('&seed_path', '&pdb_path')
  STORAGE (MAXSIZE 2G);

ALTER PLUGGABLE DATABASE grpc_29354_queen_rosts_db OPEN;
ALTER PLUGGABLE DATABASE grpc_29354_queen_rosts_db SAVE STATE;

-- Evidence: this must show READ WRITE.
COLUMN name FORMAT A30
SELECT name, open_mode FROM v$pdbs WHERE name = 'GRPC_29354_QUEEN_ROSTS_DB';
