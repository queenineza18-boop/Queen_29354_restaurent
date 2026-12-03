-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV, Task 7 - load the raw files into a staging table
-- Run as queen_admin inside the PDB, after 04_views.sql:
--         @05_staging_load.sql
--
-- How the files get in
--   The six receipt files and the product catalogue are read straight from the
--   folder with two external tables. Nothing is typed in by hand, and the same
--   script reloads the next extract without editing.
--
--   Before running this script, copy the seven CSVs to a folder the database
--   can read (on the lab machine /home/oracle/rosts_stage) and change the path
--   in the CREATE DIRECTORY statement below. queen_admin has DBA, so it may
--   create the directory object.
--
--   If the lab does not allow directories, the same two tables can be filled
--   from SQL Developer's Import Data wizard or SQL*Loader; the columns below are
--   the layout to import into.
--
-- Why every staging column is text
--   A staging load must not reject a row. If sale date were a DATE column, the
--   one badly written date would abort the file and hide the other defects.
--   Everything arrives as VARCHAR2, and 06_clean.sql converts and counts.

SET SERVEROUTPUT ON
SET DEFINE OFF

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- ---------------------------------------------------------------------------
-- 1. The staging tables - text only, no constraints, no keys
-- ---------------------------------------------------------------------------
-- Drop the two staging tables if an earlier run left them behind. A plain
-- DROP would stop the script on the first run, when they do not exist.
BEGIN
  FOR t IN (SELECT table_name FROM user_tables
             WHERE table_name IN ('STG_RECEIPT','STG_PRODUCT'))
  LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' PURGE';
  END LOOP;
END;
/

CREATE TABLE stg_receipt (
  outlet            VARCHAR2(20),
  sale_date         VARCHAR2(20),
  sale_time         VARCHAR2(20),
  net_sales         VARCHAR2(30),
  tax               VARCHAR2(30),
  total_amount      VARCHAR2(30),
  receipt_number    VARCHAR2(40),
  items             VARCHAR2(400),
  total_item        VARCHAR2(10),
  payment_method    VARCHAR2(30),
  use_loyalty_card  VARCHAR2(5),
  -- filled by 06_clean.sql
  sale_ts           TIMESTAMP,
  net_num           NUMBER(12,3),
  tax_num           NUMBER(12,3),
  total_num         NUMBER(12,2),
  qty_num           NUMBER(6),
  loyalty_flag      CHAR(1),
  method_code       VARCHAR2(10)
);

CREATE TABLE stg_product (
  product_id        VARCHAR2(10),
  product_name      VARCHAR2(120),
  variant           VARCHAR2(80),
  category          VARCHAR2(60),
  price             VARCHAR2(20),
  description       VARCHAR2(400),
  -- filled by 06_clean.sql
  product_id_num    NUMBER(10),
  price_num         NUMBER(12,2)
);

-- ---------------------------------------------------------------------------
-- 2. Where the files are
-- ---------------------------------------------------------------------------
CREATE OR REPLACE DIRECTORY rosts_stage AS '/home/oracle/rosts_stage';

-- ---------------------------------------------------------------------------
-- 3. External tables - the CSV is read as if it were a table
--    OPTIONALLY ENCLOSED BY '\"' because the catalogue description column
--    contains commas. LRTRIM removes the carriage return from Windows files.
-- ---------------------------------------------------------------------------
BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE ext_receipt PURGE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE ext_product PURGE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE ext_receipt (
  outlet            VARCHAR2(20),
  sale_date         VARCHAR2(20),
  sale_time         VARCHAR2(20),
  net_sales         VARCHAR2(30),
  tax               VARCHAR2(30),
  total_amount      VARCHAR2(30),
  receipt_number    VARCHAR2(40),
  items             VARCHAR2(400),
  total_item        VARCHAR2(10),
  payment_method    VARCHAR2(30),
  use_loyalty_card  VARCHAR2(5)
)
ORGANIZATION EXTERNAL (
  TYPE ORACLE_LOADER
  DEFAULT DIRECTORY rosts_stage
  ACCESS PARAMETERS (
    RECORDS DELIMITED BY NEWLINE
    BADFILE     rosts_stage:'receipt.bad'
    DISCARDFILE rosts_stage:'receipt.dsc'
    LOGFILE     rosts_stage:'receipt.log'
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '\"' LRTRIM
  )
  LOCATION ('pos_shop001_2025-01-02.csv',
            'pos_shop001_2025-01-03.csv',
            'pos_shop001_2025-01-04.csv',
            'pos_shop001_2025-01-05.csv',
            'pos_shop001_2025-01-06.csv',
            'pos_shop001_2025-01-07.csv')
)
REJECT LIMIT UNLIMITED;

CREATE TABLE ext_product (
  product_id        VARCHAR2(10),
  product_name      VARCHAR2(120),
  variant           VARCHAR2(80),
  category          VARCHAR2(60),
  price             VARCHAR2(20),
  description       VARCHAR2(400)
)
ORGANIZATION EXTERNAL (
  TYPE ORACLE_LOADER
  DEFAULT DIRECTORY rosts_stage
  ACCESS PARAMETERS (
    RECORDS DELIMITED BY NEWLINE
    BADFILE     rosts_stage:'product.bad'
    DISCARDFILE rosts_stage:'product.dsc'
    LOGFILE     rosts_stage:'product.log'
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '\"' LRTRIM
  )
  LOCATION ('products_catalog.csv')
)
REJECT LIMIT UNLIMITED;

-- ---------------------------------------------------------------------------
-- 4. Copy the files into staging
--    The header line of each CSV is text, so it loads like any other row; the
--    DELETE statements take it out again. Nothing is "fixed" here: the rows
--    go in exactly as the till wrote them.
-- ---------------------------------------------------------------------------
INSERT INTO stg_receipt (outlet, sale_date, sale_time, net_sales, tax,
                         total_amount, receipt_number, items, total_item,
                         payment_method, use_loyalty_card)
SELECT outlet, sale_date, sale_time, net_sales, tax,
       total_amount, receipt_number, items, total_item,
       payment_method, use_loyalty_card
FROM   ext_receipt;

INSERT INTO stg_product (product_id, product_name, variant, category, price, description)
SELECT product_id, product_name, variant, category, price, description
FROM   ext_product;

-- The header rows. 6 receipt files = 6 rows, one catalogue = 1 row.
DELETE FROM stg_receipt WHERE UPPER(TRIM(outlet)) = 'OUTLET';
DELETE FROM stg_product WHERE UPPER(TRIM(product_id)) = 'PRODUCTID';

COMMIT;

-- ---------------------------------------------------------------------------
-- 5. Straight after the load: 550 receipts and 96 products
-- ---------------------------------------------------------------------------
SELECT COUNT(*) AS stg_receipt_rows FROM stg_receipt;
SELECT COUNT(*) AS stg_product_rows FROM stg_product;

SELECT COUNT(*) AS distinct_receipts FROM (SELECT DISTINCT receipt_number FROM stg_receipt);
SELECT MIN(sale_date) AS first_day, MAX(sale_date) AS last_day FROM stg_receipt;
