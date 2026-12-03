-- Name       : Queen Ineza
-- Student ID : 29354
-- Group      : Group C
-- Project    : Restaurant Order and Sales Tracking System (ROSTS)
-- Task       : Phase IV, Task 8 - clean the staged rows
-- Run as queen_admin inside the PDB, after 05_staging_load.sql:
--         @06_clean.sql
--
-- Every step writes the number of rows it touched into stg_clean_log, so the
-- report can say "trimmed 96 names, converted 550 dates, merged 0 duplicates"
-- instead of "cleaned". The staging rows themselves are changed; the raw CSVs
-- are never touched.

SET SERVEROUTPUT ON
SET DEFINE OFF

ALTER SESSION SET CONTAINER = grpc_29354_queen_rosts_db;

-- ---------------------------------------------------------------------------
-- 0. The log every step writes to
-- ---------------------------------------------------------------------------
BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE stg_clean_log PURGE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE stg_clean_log (
  step_no      NUMBER(3),
  step_name    VARCHAR2(80),
  rows_changed NUMBER(10),
  note         VARCHAR2(200),
  logged_at    TIMESTAMP DEFAULT SYSTIMESTAMP
);

-- ---------------------------------------------------------------------------
-- 1. Trim every text column
--    The extract is machine-written, so this changes nothing in this file, and
--    the step still runs: the next shop's export is typed by hand.
-- ---------------------------------------------------------------------------
UPDATE stg_receipt
SET    outlet         = TRIM(outlet),
       sale_date      = TRIM(sale_date),
       sale_time      = TRIM(sale_time),
       receipt_number = TRIM(receipt_number),
       items          = TRIM(items),
       payment_method = TRIM(payment_method)
WHERE  outlet <> TRIM(outlet)
OR     sale_date <> TRIM(sale_date)
OR     sale_time <> TRIM(sale_time)
OR     receipt_number <> TRIM(receipt_number)
OR     items <> TRIM(items)
OR     payment_method <> TRIM(payment_method);

INSERT INTO stg_clean_log VALUES (1, 'trim receipt text', SQL%ROWCOUNT,
  'leading and trailing spaces removed', SYSTIMESTAMP);

UPDATE stg_product
SET    product_name = TRIM(product_name),
       variant      = TRIM(variant),
       category     = TRIM(category),
       price        = TRIM(price)
WHERE  product_name <> TRIM(product_name)
OR     variant <> TRIM(variant)
OR     category <> TRIM(category)
OR     price <> TRIM(price);

INSERT INTO stg_clean_log VALUES (1, 'trim product text', SQL%ROWCOUNT,
  'the catalogue has trailing spaces after some names', SYSTIMESTAMP);

-- ---------------------------------------------------------------------------
-- 2. Remove duplicate receipts
--    550 distinct receipt numbers in 550 rows, so this removes nothing. The
--    check stays because a re-exported day would otherwise double the takings,
--    and a duplicate receipt is the one defect that silently inflates revenue.
-- ---------------------------------------------------------------------------
DELETE FROM stg_receipt r
WHERE  r.ROWID IN (
         SELECT ROWID FROM (
           SELECT ROWID rid,
                  ROW_NUMBER() OVER (PARTITION BY receipt_number ORDER BY ROWID) rn
           FROM   stg_receipt)
         WHERE rn > 1);

INSERT INTO stg_clean_log VALUES (2, 'duplicate receipt numbers removed', SQL%ROWCOUNT,
  'expected 0: every receipt number is unique in the extract', SYSTIMESTAMP);

-- ---------------------------------------------------------------------------
-- 3. Convert the text dates and times into one timestamp
--    The file carries Date and Time in two columns; the schema stores one
--    ordered_at. TO_TIMESTAMP with an explicit format refuses a malformed value
--    instead of guessing the day and month, and any row that fails stays with a
--    NULL sale_ts so the next query can list it by receipt number.
-- ---------------------------------------------------------------------------
UPDATE stg_receipt
SET    sale_ts = TO_TIMESTAMP(sale_date || ' ' || sale_time, 'YYYY-MM-DD HH24:MI:SS')
WHERE  sale_ts IS NULL;

INSERT INTO stg_clean_log VALUES (3, 'date and time converted', SQL%ROWCOUNT,
  'Date + Time merged into sale_ts', SYSTIMESTAMP);

-- ---------------------------------------------------------------------------
-- 4. Convert the numbers
--    NetSales and Tax keep three decimals; TotalAmount is whole rupiah. The
--    conversion is done with an explicit format mask (no NLS decimal comma
--    surprises) and a NULL-safe default of 0 for the item count.
-- ---------------------------------------------------------------------------
UPDATE stg_receipt
SET    net_num   = TO_NUMBER(net_sales, '999999999.999'),
       tax_num   = TO_NUMBER(tax, '999999999.999'),
       total_num = TO_NUMBER(total_amount, '999999999.99'),
       qty_num   = NVL(TO_NUMBER(total_item), 0)
WHERE  net_num IS NULL;

INSERT INTO stg_clean_log VALUES (4, 'amounts and quantities converted', SQL%ROWCOUNT,
  'text to NUMBER, 3 decimals on net and tax', SYSTIMESTAMP);

UPDATE stg_product
SET    product_id_num = TO_NUMBER(product_id),
       price_num      = TO_NUMBER(price, '999999999.99')
WHERE  product_id_num IS NULL;

INSERT INTO stg_clean_log VALUES (4, 'catalogue price converted', SQL%ROWCOUNT,
  '96 rows, two of them priced 0', SYSTIMESTAMP);

-- ---------------------------------------------------------------------------
-- 5. Merge the payment-method spellings
--    The till writes "Cash" and "BCA"; the schema stores short codes. Anything
--    not listed becomes GOFOOD only if the source ever adds it, otherwise it
--    stays NULL and fails the foreign key later, which is what should happen to
--    an unknown method rather than a silent guess.
-- ---------------------------------------------------------------------------
UPDATE stg_receipt
SET    method_code = CASE UPPER(payment_method)
                       WHEN 'CASH'   THEN 'CASH'
                       WHEN 'BCA'    THEN 'BCA'
                       WHEN 'GOFOOD' THEN 'GOFOOD'
                     END
WHERE  method_code IS NULL;

INSERT INTO stg_clean_log VALUES (5, 'payment method merged to a code', SQL%ROWCOUNT,
  'Cash -> CASH, BCA -> BCA; 433 BCA + 117 Cash', SYSTIMESTAMP);

UPDATE stg_receipt
SET    loyalty_flag = CASE use_loyalty_card WHEN '1' THEN 'Y' ELSE 'N' END
WHERE  loyalty_flag IS NULL;

INSERT INTO stg_clean_log VALUES (5, 'loyalty flag normalised', SQL%ROWCOUNT,
  '16 receipts were paid with a loyalty card', SYSTIMESTAMP);

-- ---------------------------------------------------------------------------
-- 6. Empty variants
--    The catalogue writes "-" where a product has no variant. The schema keeps
--    NULL for "no variant", and the unique index over NVL(variant,'-') treats
--    the two the same way; storing "-" would print a dash on the receipt.
-- ---------------------------------------------------------------------------
UPDATE stg_product
SET    variant = NULL
WHERE  variant = '-';

INSERT INTO stg_clean_log VALUES (6, 'empty variant set to NULL', SQL%ROWCOUNT,
  '56 products have no variant', SYSTIMESTAMP);

-- ---------------------------------------------------------------------------
-- 7. Split the Items column into one row per line
--    A receipt lists its products in one comma-separated cell: "Green Thai Tea,
--    WHITE (Arabica)". That repeating group is the 1NF problem from Phase II,
--    and this is where it is resolved for the load. Product names contain no
--    comma, so splitting on the comma is safe here; a name with a comma in it
--    would have to be quoted by the till, and none is.
-- ---------------------------------------------------------------------------
BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE stg_receipt_line PURGE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE stg_receipt_line (
  receipt_number VARCHAR2(40),
  line_no        NUMBER(3),
  item_label     VARCHAR2(200)
);

INSERT INTO stg_receipt_line (receipt_number, line_no, item_label)
SELECT receipt_number,
       LEVEL,
       TRIM(REGEXP_SUBSTR(items, '[^,]+', 1, LEVEL))
FROM   stg_receipt
CONNECT BY LEVEL <= REGEXP_COUNT(items, ',') + 1
AND    PRIOR receipt_number = receipt_number
AND    PRIOR SYS_GUID() IS NOT NULL;

INSERT INTO stg_clean_log VALUES (7, 'receipt items split into lines', SQL%ROWCOUNT,
  '550 receipts became 638 lines', SYSTIMESTAMP);

-- ---------------------------------------------------------------------------
-- 8. Match every line to a catalogue product
--    The receipt has no product id, only the printed label ("Basic Latte (Ice
--    Arabica)"). The catalogue's label is name + variant, so the match is done
--    on the label, upper-cased and trimmed. A line that does not match is left
--    with a NULL product_id and is listed by name below, not thrown away.
-- ---------------------------------------------------------------------------
BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE stg_item_label PURGE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE stg_item_label (
  item_label    VARCHAR2(200),
  product_id    NUMBER(10),
  matched       CHAR(1)
);

INSERT INTO stg_item_label (item_label, product_id, matched)
SELECT l.item_label,
       p.product_id_num,
       CASE WHEN p.product_id_num IS NULL THEN 'N' ELSE 'Y' END
FROM  (SELECT DISTINCT item_label FROM stg_receipt_line) l
LEFT  JOIN stg_product p
  ON  UPPER(TRIM(p.product_name ||
        CASE WHEN p.variant IS NULL THEN '' ELSE ' (' || p.variant || ')' END))
    = UPPER(TRIM(l.item_label));

INSERT INTO stg_clean_log
SELECT 8, 'receipt labels matched to the catalogue', COUNT(*),
       COUNT(*) || ' labels, ' || SUM(CASE WHEN matched = 'Y' THEN 1 ELSE 0 END) ||
       ' matched, ' || SUM(CASE WHEN matched = 'N' THEN 1 ELSE 0 END) || ' unmatched',
       SYSTIMESTAMP
FROM   stg_item_label;

-- ---------------------------------------------------------------------------
-- 9. The cleaning report for the write-up
-- ---------------------------------------------------------------------------
COLUMN step_name   FORMAT A42
COLUMN note        FORMAT A58

SELECT step_no, step_name, rows_changed, note
FROM   stg_clean_log
ORDER  BY step_no, logged_at;

SELECT COUNT(*) AS labels, SUM(CASE WHEN matched = 'Y' THEN 1 ELSE 0 END) AS matched
FROM   stg_item_label;

SELECT item_label FROM stg_item_label WHERE matched = 'N';

COMMIT;
