/* =============================================================================
   PROJECT     : Reliance Laptop Sales - Product Data Cleaning
   FILE        : product_data_cleaning.sql
   DATABASE    : MySQL 8.0+  (uses window functions)
   SOURCE      : relience_laptop.relience   (raw transactional sales table)
   OUTPUT      : relience_laptop.pro_info   (clean product dimension table)
   ============================================================================= */


/* -----------------------------------------------------------------------------
   STEP 0 : Session setup
   Purpose : Select the database and remove any earlier copy of the working
             table so the script can be re-run from the beginning.
   Result  : No output. pro_info does not exist yet.
   ----------------------------------------------------------------------------- */
USE relience_laptop;

DROP TABLE IF EXISTS pro_info;


/* -----------------------------------------------------------------------------
   STEP 1 : Create the working table
   Purpose : Copy only the product-related columns from the raw table into a
             new table so the raw data stays untouched.
   Result  : Table pro_info exists with 17 columns and one row per source row.
   ----------------------------------------------------------------------------- */
CREATE TABLE pro_info AS
SELECT idx_no,
       productid,
       series,
       processorbrand,
       modelcode,
       processormodel,
       ram_gb,
       brand,
       modelname,
       StorageCapacity_GB,
       OperatingSystem,
       color,
       launchyear,
       ProductCategory,
       GRAPHICSCARD,
       STORAGETYPE,
       SCREENSIZE_INCH
FROM relience;


/* -----------------------------------------------------------------------------
   STEP 2 : Verify table structure
   Purpose : Confirm the number of columns that were created.
   Result  : A single value, total_column = 17.
   ----------------------------------------------------------------------------- */
SELECT COUNT(*) AS "total_column"
FROM information_schema.columns
WHERE table_name   = "pro_info"
  AND table_schema = "relience_laptop";


/* -----------------------------------------------------------------------------
   STEP 3 : Convert blank strings to NULL and trim whitespace
   Purpose : Blank values ('' or spaces only) are "hidden" missing values that
             COUNT / IS NULL checks cannot see. This step trims every text
             column and converts empty strings to NULL.
   Result  : All blank values are now real NULLs; no column has leading or
             trailing spaces.
   ----------------------------------------------------------------------------- */
UPDATE PRO_INFO
SET GraphicsCard       = NULLIF(TRIM(GraphicsCard), ''),
    Brand              = NULLIF(TRIM(Brand), ''),
    Series             = NULLIF(TRIM(Series), ''),
    ModelName          = NULLIF(TRIM(ModelName), ''),
    ModelCode          = NULLIF(TRIM(ModelCode), ''),
    ProcessorBrand     = NULLIF(TRIM(ProcessorBrand), ''),
    ProcessorModel     = NULLIF(TRIM(ProcessorModel), ''),
    RAM_GB             = NULLIF(TRIM(RAM_GB), ''),
    StorageType        = NULLIF(TRIM(StorageType), ''),
    StorageCapacity_GB = NULLIF(TRIM(StorageCapacity_GB), ''),
    GraphicsCard       = NULLIF(TRIM(GraphicsCard), ''),
    ScreenSize_inch    = NULLIF(TRIM(ScreenSize_inch), ''),
    OperatingSystem    = NULLIF(TRIM(OperatingSystem), ''),
    Color              = NULLIF(TRIM(Color), ''),
    LaunchYear         = NULLIF(TRIM(LaunchYear), ''),
    ProductCategory    = NULLIF(TRIM(ProductCategory), '');


/* -----------------------------------------------------------------------------
   STEP 4 : Standardise RAM_GB
   Purpose : RAM values are stored in mixed formats (e.g. '8GB' and '8').
             (a) Inspect the distinct values.
             (b) Remove the 'GB' suffix so only the numeric value remains,
                 which allows the column to be converted to INT in Step 13.
   Result  : (a) List of distinct RAM values.
             (b) RAM_GB contains only numbers (4, 8, 16, 32, 64) stored as text.
   ----------------------------------------------------------------------------- */
-- (a) Check values
SELECT DISTINCT RAM_GB FROM PRO_INFO;

-- (b) Standardise values
UPDATE PRO_INFO
SET RAM_GB = CASE
                 WHEN RAM_GB = '4GB'  THEN '4'
                 WHEN RAM_GB = '8GB'  THEN '8'
                 WHEN RAM_GB = '16GB' THEN '16'
                 WHEN RAM_GB = '32GB' THEN '32'
                 WHEN RAM_GB = '64GB' THEN '64'
                 ELSE TRIM(RAM_GB)
             END;


/* -----------------------------------------------------------------------------
   STEP 5 : Inspect table structure and data types
   Purpose : Review the current column data types before reformatting the
             storage column.
   Result  : Column list with the current data types of pro_info.
   ----------------------------------------------------------------------------- */
DESC pro_info;


/* -----------------------------------------------------------------------------
   STEP 6 : Format StorageCapacity_GB
   Purpose : Convert the raw storage number into a readable label.
             Values of 1024 or more are shown in terabytes (e.g. 1024 -> '1.0 TB'),
             smaller values in gigabytes (e.g. 512 -> '512 GB').
   Result  : StorageCapacity_GB contains text such as '256 GB', '512 GB',
             '1.0 TB'. Run this step only once, otherwise the labels are
             re-processed.
   ----------------------------------------------------------------------------- */
UPDATE pro_info
SET StorageCapacity_GB = CASE
                             WHEN StorageCapacity_GB >= 1024
                                 THEN CONCAT(ROUND(StorageCapacity_GB / 1024, 1), ' TB')
                             ELSE CONCAT(StorageCapacity_GB, ' GB')
                         END;


/* -----------------------------------------------------------------------------
   STEP 7 : Fill missing GraphicsCard using the same ProductID
   Purpose : A product may have a NULL graphics card on one row but a value on
             another row of the same ProductID.
             (a) List the rows with a NULL graphics card.
             (b) Preview the value each NULL row can be filled with.
             (c) Fill the NULLs with the most frequent graphics card of that
                 ProductID.
             (d) Alternative method that gives the same result, using
                 MAX(GraphicsCard) per ProductID.
             (e) Check how many NULLs remain.
   Result  : (a) Rows with missing graphics card.
             (b) ProductID, current (NULL) and existing graphics card.
             (c)-(d) NULLs are filled wherever the ProductID has a known value.
             (e) Remaining NULLs = products with no graphics card on any row.
   ----------------------------------------------------------------------------- */
-- (a) Rows with NULL graphics card
SELECT graphicscard FROM pro_info WHERE graphicscard IS NULL;

-- (b) Preview
SELECT p.ProductID,
       p.GRAPHICSCARD AS Current_GraphicsCard,
       M.GRAPHICSCARD AS Existing_GraphicsCard
FROM PRO_INFO p
JOIN (SELECT DISTINCT ProductID, GRAPHICSCARD
      FROM PRO_INFO
      WHERE ProductID IS NOT NULL
        AND GRAPHICSCARD IS NOT NULL) M
  ON p.ProductID = M.ProductID
WHERE p.GRAPHICSCARD IS NULL;

-- (c) Fill with the most frequent value per ProductID
UPDATE PRO_INFO p
JOIN (SELECT ProductID, GRAPHICSCARD
      FROM (SELECT ProductID,
                   GRAPHICSCARD,
                   ROW_NUMBER() OVER (PARTITION BY ProductID
                                      ORDER BY COUNT(*) DESC) AS rn
            FROM PRO_INFO
            WHERE ProductID IS NOT NULL
              AND GRAPHICSCARD IS NOT NULL
            GROUP BY ProductID, GRAPHICSCARD) ranked
      WHERE rn = 1) M
  ON p.ProductID = M.ProductID
SET p.GRAPHICSCARD = M.GRAPHICSCARD
WHERE p.GRAPHICSCARD IS NULL;

-- (d) Alternative query for the same result
UPDATE PRO_INFO p
JOIN (SELECT ProductID,
             MAX(GRAPHICSCARD) AS valid_graphicscard
      FROM PRO_INFO
      WHERE GRAPHICSCARD IS NOT NULL
      GROUP BY ProductID) t
  ON p.ProductID = t.ProductID
SET p.GRAPHICSCARD = t.valid_graphicscard
WHERE p.GRAPHICSCARD IS NULL;

-- (e) Remaining NULLs
SELECT GRAPHICSCARD FROM PRO_INFO WHERE GRAPHICSCARD IS NULL;


/* -----------------------------------------------------------------------------
   STEP 8 : Make LaunchYear consistent per ProductID
   Purpose : A product should have a single launch year, but some ProductIDs
             carry different years on different rows. The year that appears
             most often is treated as correct.
             (a) View all ProductID / LaunchYear pairs.
             (b) Count how often each year occurs per ProductID.
             (c) Preview rows whose year differs from the most frequent year.
             (d) Apply the correction.
   Result  : (a)-(b) Review tables.
             (c) Rows that will change (Current_LaunchYear vs Expected_LaunchYear).
             (d) Every ProductID has one LaunchYear.
   ----------------------------------------------------------------------------- */
-- (a) Raw view
SELECT productid, launchyear FROM pro_info;

-- (b) Frequency of each launch year per product
SELECT ProductID,
       LaunchYear,
       COUNT(*) AS frequency_count
FROM pro_info
WHERE ProductID IS NOT NULL
  AND LaunchYear IS NOT NULL
GROUP BY ProductID, LaunchYear
ORDER BY ProductID, frequency_count DESC;

-- (c) Preview of the expected launch year
SELECT p.ProductID,
       p.LaunchYear AS Current_LaunchYear,
       M.LaunchYear AS Expected_LaunchYear
FROM pro_info p
JOIN (SELECT ProductID,
             LaunchYear,
             ROW_NUMBER() OVER (PARTITION BY ProductID
                                ORDER BY COUNT(*) DESC) AS rn
      FROM pro_info
      WHERE ProductID IS NOT NULL
        AND LaunchYear IS NOT NULL
      GROUP BY ProductID, LaunchYear) M
  ON p.ProductID = M.ProductID
WHERE M.rn = 1
  AND p.LaunchYear <> M.LaunchYear;

-- (d) Apply the correction
UPDATE pro_info p
JOIN (SELECT ProductID,
             LaunchYear,
             ROW_NUMBER() OVER (PARTITION BY ProductID
                                ORDER BY COUNT(*) DESC) AS rn
      FROM pro_info
      WHERE ProductID IS NOT NULL
        AND LaunchYear IS NOT NULL
      GROUP BY ProductID, LaunchYear) m
  ON p.ProductID = m.ProductID
SET p.LaunchYear = m.LaunchYear
WHERE m.rn = 1
  AND p.LaunchYear IS NOT NULL
  AND p.LaunchYear <> m.LaunchYear;


/* -----------------------------------------------------------------------------
   STEP 9 : Make ProcessorModel consistent per ProductID
   Purpose : The frequency check shows that some ProductIDs have different
             processor models on different rows. The most frequent processor
             model of each ProductID is treated as correct.
             (a) Count how often each processor model occurs per ProductID.
             (b) Preview rows whose processor model differs from the most
                 frequent one.
             (c) Example fix for a single product (PRD-20064), using LIMIT.
             (d) Verify the example.
             (e) Apply the fix to all products (also fills NULL models).
   Result  : (a)-(b) Review tables.
             (c)-(d) PRD-20064 has one processor model.
             (e) Every ProductID has a single processor model.
   ----------------------------------------------------------------------------- */
-- (a) Frequency of processor models per product
SELECT ProductID,
       ProcessorModel,
       COUNT(*) AS frequency_count
FROM pro_info
WHERE ProductID IS NOT NULL
  AND ProcessorModel IS NOT NULL
GROUP BY ProductID, ProcessorModel
ORDER BY ProductID, frequency_count DESC;

-- (b) Preview of the expected processor model
SELECT p.ProductID,
       p.ProcessorModel   AS Current_ProcessorModel,
       temp.ProcessorModel AS Expected_ProcessorModel
FROM pro_info p
JOIN (SELECT ProductID,
             ProcessorModel,
             ROW_NUMBER() OVER (PARTITION BY ProductID
                                ORDER BY COUNT(*) DESC) AS rn
      FROM pro_info p
      WHERE ProcessorModel IS NOT NULL
      GROUP BY ProductID, ProcessorModel) AS temp
  ON temp.ProductID = p.ProductID
 AND temp.rn = 1
WHERE p.ProcessorModel IS NOT NULL
  AND p.ProcessorModel <> temp.ProcessorModel;

-- (c) Single-product example (PRD-20064)
UPDATE pro_info
SET processormodel = (SELECT processormodel
                      FROM (SELECT processormodel
                            FROM pro_info
                            WHERE productid = 'PRD-20064'
                            GROUP BY processormodel
                            ORDER BY COUNT(*) DESC
                            LIMIT 1) AS temp)
WHERE productid = 'PRD-20064';

-- (d) Verify the example
SELECT productid, processormodel FROM pro_info WHERE productid = 'PRD-20064';

-- (e) Apply to all products
UPDATE PRO_INFO p
JOIN (SELECT ProductID, ProcessorModel
      FROM (SELECT ProductID,
                   ProcessorModel,
                   ROW_NUMBER() OVER (PARTITION BY ProductID
                                      ORDER BY COUNT(*) DESC) AS rn
            FROM PRO_INFO
            WHERE ProductID IS NOT NULL
              AND ProcessorModel IS NOT NULL
            GROUP BY ProductID, ProcessorModel) ranked
      WHERE rn = 1) t
  ON p.ProductID = t.ProductID
SET p.ProcessorModel = t.ProcessorModel
WHERE p.ProcessorModel IS NULL
   OR p.ProcessorModel <> t.ProcessorModel;


/* -----------------------------------------------------------------------------
   STEP 10 : Standardise Brand
   Purpose : Fix inconsistent brand capitalisation ('realme' -> 'Realme',
             'samsung' -> 'Samsung'). First inspect the distinct values.
   Result  : Brand values are consistently capitalised and trimmed.
   ----------------------------------------------------------------------------- */
SELECT DISTINCT brand FROM pro_info;

UPDATE pro_info
SET BRAND = CASE
                WHEN BRAND = 'realme'  THEN 'Realme'
                WHEN BRAND = 'samsung' THEN 'Samsung'
                ELSE TRIM(BRAND)
            END;


/* -----------------------------------------------------------------------------
   STEP 11 : Remove duplicate ProductIDs
   Purpose : The source holds one row per sale, so a product repeats many
             times. Keep only the first row (lowest idx_no) of each ProductID.
             (a) Preview the rows that will be deleted.
             (b) Delete them.
             (c) Review the result.
   Result  : (a) The duplicate rows.
             (b) pro_info holds one row per ProductID.
             (c) The deduplicated product table.
   ----------------------------------------------------------------------------- */
-- (a) Preview duplicates
SELECT *
FROM pro_info
WHERE idx_no NOT IN (SELECT MIN(idx_no)
                     FROM (SELECT idx_no, ProductID
                           FROM pro_info) AS x
                     GROUP BY ProductID);

-- (b) Delete duplicates
DELETE FROM pro_info
WHERE idx_no NOT IN (SELECT MIN(idx_no)
                     FROM (SELECT idx_no, ProductID
                           FROM pro_info) AS x
                     GROUP BY ProductID);

-- (c) Review
SELECT * FROM pro_info;


/* -----------------------------------------------------------------------------
   STEP 12 : Fix invalid ScreenSize_inch values
   Purpose : A screen size of 55 inches is not realistic for a laptop.
             (a) List the distinct screen sizes.
             (b) Inspect the products with a size of 55.
             (c) Inspect one example product (PRD-20171).
             (d) Check whether the same ProductID has other valid sizes that
                 could replace the 55 value.
             (e) Set the invalid value to NULL.
   Result  : (a)-(c) Review tables.
             (d) ProductIDs that have several sizes, including 55.
             (e) No row has a screen size of 55; those values are now NULL.
   ----------------------------------------------------------------------------- */
-- (a) Distinct screen sizes
SELECT DISTINCT screensize_inch FROM pro_info;

-- (b) Products with size 55
SELECT productid, screensize_inch FROM pro_info WHERE screensize_inch = '55';

-- (c) Example product
SELECT productid, screensize_inch FROM pro_info WHERE productid = 'PRD-20171';

-- (d) ProductIDs with several sizes, one of which is 55
SELECT ProductID,
       COUNT(DISTINCT SCREENSIZE_INCH) AS Size_Count,
       GROUP_CONCAT(DISTINCT SCREENSIZE_INCH
                    ORDER BY SCREENSIZE_INCH
                    SEPARATOR ', ') AS Available_Sizes
FROM PRO_INFO
WHERE ProductID IS NOT NULL
  AND SCREENSIZE_INCH IS NOT NULL
GROUP BY ProductID
HAVING COUNT(DISTINCT SCREENSIZE_INCH) > 1
   AND SUM(SCREENSIZE_INCH = 55) > 0;

-- (e) Set the invalid value to NULL
UPDATE pro_info
SET screensize_inch = NULL
WHERE screensize_inch = 55;

SELECT * FROM pro_info;


/* -----------------------------------------------------------------------------
   STEP 13 : Apply final data types
   Purpose : Convert every column to an explicit, appropriate data type
             (numeric RAM as INT, screen size as DECIMAL, launch year as YEAR,
             text columns as VARCHAR) so the table is analysis-ready.
   Result  : pro_info has correctly typed columns.
   ----------------------------------------------------------------------------- */
ALTER TABLE PRO_INFO
    MODIFY COLUMN ProductID          VARCHAR(255),
    MODIFY COLUMN Brand              VARCHAR(50),
    MODIFY COLUMN Series             VARCHAR(100),
    MODIFY COLUMN ModelName          VARCHAR(255),
    MODIFY COLUMN ModelCode          VARCHAR(30),
    MODIFY COLUMN ProcessorBrand     VARCHAR(30),
    MODIFY COLUMN ProcessorModel     VARCHAR(100),
    MODIFY COLUMN RAM_GB             INT,
    MODIFY COLUMN StorageType        VARCHAR(30),
    MODIFY COLUMN StorageCapacity_GB VARCHAR(100),
    MODIFY COLUMN GraphicsCard       VARCHAR(150),
    MODIFY COLUMN ScreenSize_inch    DECIMAL(4,2),
    MODIFY COLUMN OperatingSystem    VARCHAR(100),
    MODIFY COLUMN Color              VARCHAR(30),
    MODIFY COLUMN LaunchYear         YEAR,
    MODIFY COLUMN ProductCategory    VARCHAR(50);


/* -----------------------------------------------------------------------------
   STEP 14 : Final structure check
   Purpose : Confirm that the data types were applied.
   Result  : Column list showing the final data types of pro_info.
   ----------------------------------------------------------------------------- */
DESC pro_info;
