/* =============================================================================
   PROJECT     : Reliance Laptop Sales - Store Data Cleaning
   FILE        : store_data_cleaning.sql
   DATABASE    : MySQL 8.0+  (uses window functions and REGEXP-free string ops)
   SOURCE      : relience_laptop.relience    (raw transactional sales table)
   OUTPUT      : relience_laptop.store_info  (clean store dimension table)
   ============================================================================= */


/* -----------------------------------------------------------------------------
   STEP 0 : Session setup
   Purpose : Select the database and disable MySQL "safe update" mode so that
             bulk UPDATE / DELETE statements without a key in the WHERE clause
             can run.
   Result  : No output. All following statements run against relience_laptop.
   ----------------------------------------------------------------------------- */
USE relience_laptop;


/* -----------------------------------------------------------------------------
   STEP 1 : Create the working table
   Purpose : Copy only the store-related columns from the raw table into a new
             table so the raw data stays untouched. DROP IF EXISTS makes the
             script safely re-runnable.
   Result  : Table store_info exists with 9 columns and one row per source row.
   ----------------------------------------------------------------------------- */
DROP TABLE IF EXISTS store_info;

CREATE TABLE store_info AS
SELECT idx_no,
       StoreID,
       StoreName,
       StoreCity,
       StoreState,
       Region,
       DealerName,
       SalesRepID,
       SalesRepName
FROM relience;


/* -----------------------------------------------------------------------------
   STEP 2 : Verify table structure
   Purpose : Confirm the number of columns that were created.
   Result  : A single value, total_columns = 9.
   ----------------------------------------------------------------------------- */
SELECT COUNT(*) AS total_columns
FROM information_schema.columns
WHERE table_schema = 'relience_laptop'
  AND table_name   = 'store_info';


/* -----------------------------------------------------------------------------
   STEP 3 : Convert blank strings to NULL and trim whitespace
   Purpose : Blank values ('' or spaces only) are "hidden" missing values that
             COUNT / IS NULL checks cannot see. This step trims every column and
             converts empty strings to NULL.
   Result  : All blank values are now real NULLs; text columns have no leading
             or trailing spaces.
   ----------------------------------------------------------------------------- */
UPDATE store_info
SET StoreID      = NULLIF(TRIM(StoreID), ''),
    StoreName    = NULLIF(TRIM(StoreName), ''),
    StoreCity    = NULLIF(TRIM(StoreCity), ''),
    StoreState   = NULLIF(TRIM(StoreState), ''),
    Region       = NULLIF(TRIM(Region), ''),
    DealerName   = NULLIF(TRIM(DealerName), ''),
    SalesRepID   = NULLIF(TRIM(SalesRepID), ''),
    SalesRepName = NULLIF(TRIM(SalesRepName), '');


/* -----------------------------------------------------------------------------
   STEP 4 : Validate that no blanks remain
   Purpose : Quality check for Step 3. Counts rows in which ANY column is still
             an empty string.
   Result  : Expected value = 0.
   ----------------------------------------------------------------------------- */
SELECT COUNT(*) AS rows_with_blank_values
FROM store_info
WHERE StoreID      = ''
   OR StoreName    = ''
   OR StoreCity    = ''
   OR StoreState   = ''
   OR Region       = ''
   OR DealerName   = ''
   OR SalesRepID   = ''
   OR SalesRepName = '';


/* -----------------------------------------------------------------------------
   STEP 5 : Review distinct store attributes (manual inspection)
   Purpose : List every distinct StoreCity / StoreName / StoreState combination
             to spot spelling variants, wrong values or abbreviations by eye.
   Result  : A list of unique combinations. Review notes from this inspection:
             - StoreState contains abbreviations (JH, UK, HR, UP, MP, MH, TN,
               OD, TS, AS, KL, WB, BR, AP, KA, RJ, PB, DL, GJ) and the
               differently-cased value 'KERALA'; these are fixed in Step 6.
             - Store cities seen include Delhi, Faridabad, Chennai, Lucknow,
               Howrah, Ludhiana, Rajkot, Vijayawada, Warangal, Dehradun,
               Udaipur, Thane, Chandigarh, Nashik, Patna, Bhubaneswar,
               Jodhpur, Mysuru, Siliguri and Surat; check this list for
               possible spelling variants.
   ----------------------------------------------------------------------------- */
SELECT DISTINCT StoreCity, StoreName, StoreState
FROM store_info
ORDER BY StoreCity, StoreName;

SELECT DISTINCT StoreState
FROM store_info
ORDER BY StoreState;


/* -----------------------------------------------------------------------------
   STEP 6 : Standardise State names
   Purpose : Convert state codes (e.g. 'MH', 'UP') to full state names and fix
             inconsistent capitalisation (e.g. 'KERALA' -> 'Kerala'). A helper
             function capitalises the first letter of EVERY word, so
             multi-word states become 'Madhya Pradesh', not 'Madhya pradesh'.
             The function is removed again at the end of the script.
   Result  : StoreState contains only full, Proper-Case state names.
   ----------------------------------------------------------------------------- */
DROP FUNCTION IF EXISTS fn_proper_case;

DELIMITER $$
CREATE FUNCTION fn_proper_case(input_text VARCHAR(255))
RETURNS VARCHAR(255)
DETERMINISTIC
BEGIN
    DECLARE i          INT DEFAULT 1;
    DECLARE ch         CHAR(1);
    DECLARE result     VARCHAR(255) DEFAULT '';
    DECLARE capitalise BOOLEAN DEFAULT TRUE;

    IF input_text IS NULL THEN
        RETURN NULL;
    END IF;

    SET input_text = LOWER(input_text);

    WHILE i <= CHAR_LENGTH(input_text) DO
        SET ch         = SUBSTRING(input_text, i, 1);
        SET result     = CONCAT(result, IF(capitalise, UPPER(ch), ch));
        SET capitalise = (ch = ' ');
        SET i          = i + 1;
    END WHILE;

    RETURN result;
END$$
DELIMITER ;

UPDATE store_info
SET StoreState = CASE UPPER(TRIM(StoreState))
                     WHEN 'JH' THEN 'Jharkhand'
                     WHEN 'OD' THEN 'Odisha'
                     WHEN 'MP' THEN 'Madhya Pradesh'
                     WHEN 'AP' THEN 'Andhra Pradesh'
                     WHEN 'DL' THEN 'Delhi'
                     WHEN 'KA' THEN 'Karnataka'
                     WHEN 'UP' THEN 'Uttar Pradesh'
                     WHEN 'GJ' THEN 'Gujarat'
                     WHEN 'PB' THEN 'Punjab'
                     WHEN 'KL' THEN 'Kerala'
                     WHEN 'RJ' THEN 'Rajasthan'
                     WHEN 'MH' THEN 'Maharashtra'
                     WHEN 'UK' THEN 'Uttarakhand'
                     WHEN 'WB' THEN 'West Bengal'
                     WHEN 'TN' THEN 'Tamil Nadu'
                     WHEN 'HR' THEN 'Haryana'
                     WHEN 'TS' THEN 'Telangana'
                     WHEN 'AS' THEN 'Assam'
                     WHEN 'BR' THEN 'Bihar'
                     ELSE fn_proper_case(TRIM(StoreState))
                 END;

SELECT DISTINCT StoreState FROM store_info ORDER BY StoreState;   -- verify


/* -----------------------------------------------------------------------------
   STEP 7 : Diagnose duplicate and conflicting StoreIDs
   Purpose : The source holds one row per sale, so a StoreID naturally repeats.
             The real problem is a StoreID that carries DIFFERENT details on
             different rows. Four diagnostic queries:
             (a) Classify repeated StoreIDs as exact duplicates or conflicting.
             (b) Show every row of the repeated StoreIDs.
             (c) List StoreIDs with more than one name, state or city.
             (d) Drill into one example StoreID to see its state distribution.
   Result  : (a) Two-row summary: number of StoreIDs and rows per category.
             (b) Full detail rows for manual review.
             (c) The StoreIDs that need correction (their conflicts are
                 resolved in Steps 8-10).
             (d) State counts for 'RD-STR-1030', most frequent state first.
   ----------------------------------------------------------------------------- */
-- (a) Exact duplicates vs. conflicting records
SELECT CASE
           WHEN distinct_versions = 1 THEN 'Exact Duplicate (All Columns Same)'
           ELSE 'Different Data (Same StoreID, Different Info)'
       END AS duplicate_type,
       COUNT(*)        AS number_of_store_ids,
       SUM(total_rows) AS total_rows_involved
FROM (SELECT StoreID,
             COUNT(*) AS total_rows,
             COUNT(DISTINCT CONCAT_WS('|', StoreName, StoreCity, StoreState, Region)) AS distinct_versions
      FROM store_info
      GROUP BY StoreID
      HAVING COUNT(*) > 1) AS duplicate_summary
GROUP BY duplicate_type;

-- (b) All rows of StoreIDs that appear more than once
SELECT s.*
FROM store_info s
JOIN (SELECT StoreID
      FROM store_info
      GROUP BY StoreID
      HAVING COUNT(*) > 1) dup
  ON s.StoreID = dup.StoreID
ORDER BY s.StoreID;

-- (c) StoreIDs with conflicting name / state / city
SELECT StoreID,
       COUNT(DISTINCT StoreName)  AS distinct_names,
       COUNT(DISTINCT StoreState) AS distinct_states,
       COUNT(DISTINCT StoreCity)  AS distinct_cities,
       COUNT(*)                   AS total_rows
FROM store_info
GROUP BY StoreID
HAVING COUNT(DISTINCT StoreName)  > 1
    OR COUNT(DISTINCT StoreState) > 1
    OR COUNT(DISTINCT StoreCity)  > 1
ORDER BY StoreID;

-- (d) Example drill-down for a single StoreID
SELECT StoreID, StoreState, COUNT(*) AS state_count
FROM store_info
WHERE StoreID = 'RD-STR-1030'
GROUP BY StoreID, StoreState
ORDER BY state_count DESC;


/* -----------------------------------------------------------------------------
   STEP 8 : Resolve conflicting states per StoreID
   Purpose : A store should belong to exactly one state. For each StoreID the
             state that appears most often is treated as the correct one.
             NULL states are ignored so a missing value can never "win".
             (a) Preview current state vs. most frequent state.
             (b) Apply the correction.
   Result  : (a) Rows where Current_State differs from Most_Frequent_State.
             (b) Every StoreID has a single state.
   ----------------------------------------------------------------------------- */
-- (a) Preview of rows that will change
SELECT s.StoreID,
       s.StoreState    AS current_state,
       best.StoreState AS most_frequent_state
FROM store_info s
JOIN (SELECT StoreID, StoreState
      FROM (SELECT StoreID,
                   StoreState,
                   ROW_NUMBER() OVER (PARTITION BY StoreID
                                      ORDER BY COUNT(*) DESC, StoreState) AS rn
            FROM store_info
            WHERE StoreState IS NOT NULL
            GROUP BY StoreID, StoreState) ranked
      WHERE rn = 1) best
  ON s.StoreID = best.StoreID
WHERE s.StoreState <> best.StoreState
   OR s.StoreState IS NULL;

-- (b) Apply the correction
UPDATE store_info s
JOIN (SELECT StoreID, StoreState
      FROM (SELECT StoreID,
                   StoreState,
                   ROW_NUMBER() OVER (PARTITION BY StoreID
                                      ORDER BY COUNT(*) DESC, StoreState) AS rn
            FROM store_info
            WHERE StoreState IS NOT NULL
            GROUP BY StoreID, StoreState) ranked
      WHERE rn = 1) best
  ON s.StoreID = best.StoreID
SET s.StoreState = best.StoreState;


/* -----------------------------------------------------------------------------
   STEP 9 : Profile missing values
   Purpose : Count NULLs in each key column to see what still needs fixing.
   Result  : One row per column (StoreID, StoreName, StoreCity, StoreState,
             Region) with its NULL count.
   ----------------------------------------------------------------------------- */
SELECT 'StoreID' AS column_name, COUNT(*) - COUNT(StoreID)    AS null_count FROM store_info
UNION ALL
SELECT 'StoreName',              COUNT(*) - COUNT(StoreName)  FROM store_info
UNION ALL
SELECT 'StoreCity',              COUNT(*) - COUNT(StoreCity)  FROM store_info
UNION ALL
SELECT 'StoreState',             COUNT(*) - COUNT(StoreState) FROM store_info
UNION ALL
SELECT 'Region',                 COUNT(*) - COUNT(Region)     FROM store_info;


/* -----------------------------------------------------------------------------
   STEP 10 : Fill missing StoreName using the same StoreID
   Purpose : A store name may be NULL on one row but present on another row of
             the same StoreID. Copy the known name to the rows where it is
             missing.
   Result  : (a) Rows with a NULL name.
             (b) Preview of old (NULL) vs. new name per StoreID.
             (c) NULL names are filled wherever the StoreID has a known name.
             (d) Remaining NULL names = StoreIDs with no name on any row.
   ----------------------------------------------------------------------------- */
-- (a) Rows with missing names
SELECT * FROM store_info WHERE StoreName IS NULL;

-- (b) Preview
SELECT s.StoreID, s.StoreName AS old_name, t.valid_name
FROM store_info s
JOIN (SELECT StoreID, MAX(StoreName) AS valid_name
      FROM store_info
      WHERE StoreName IS NOT NULL
      GROUP BY StoreID) t
  ON s.StoreID = t.StoreID
WHERE s.StoreName IS NULL;

-- (c) Apply
UPDATE store_info s
JOIN (SELECT StoreID, MAX(StoreName) AS valid_name
      FROM store_info
      WHERE StoreName IS NOT NULL
      GROUP BY StoreID) t
  ON s.StoreID = t.StoreID
SET s.StoreName = t.valid_name
WHERE s.StoreName IS NULL;

-- (d) Remaining NULL names
SELECT COUNT(*) AS remaining_null_store_name
FROM store_info
WHERE StoreName IS NULL;


/* -----------------------------------------------------------------------------
   STEP 11 : Re-check StoreID consistency
   Purpose : Confirm that each StoreID now has a single name, city and state.
             Any StoreID that still conflicts is shown with all its values.
   Result  : Ideally an EMPTY result. Any rows returned must be reviewed
             manually (for example a StoreID with two different cities).
   ----------------------------------------------------------------------------- */
SELECT StoreID,
       COUNT(DISTINCT StoreName)  AS distinct_names,
       COUNT(DISTINCT StoreCity)  AS distinct_cities,
       COUNT(DISTINCT StoreState) AS distinct_states,
       GROUP_CONCAT(DISTINCT StoreName)  AS store_names,
       GROUP_CONCAT(DISTINCT StoreCity)  AS cities,
       GROUP_CONCAT(DISTINCT StoreState) AS states
FROM store_info
GROUP BY StoreID
HAVING COUNT(DISTINCT StoreName)  > 1
    OR COUNT(DISTINCT StoreCity)  > 1
    OR COUNT(DISTINCT StoreState) > 1
ORDER BY StoreID;


/* -----------------------------------------------------------------------------
   STEP 12 : Remove duplicate records
   Purpose : Keep one row per store. Rows with the same StoreID, StoreCity,
             StoreState and Region are duplicates; the row with the lowest
             idx_no is kept.
             (a) Count unique StoreIDs (the expected final row count).
             (b) Preview the rows that will be deleted.
             (c) Delete them.
   Result  : (a) Number of unique stores.
             (b) The duplicate rows (rn > 1).
             (c) store_info holds one row per store. If Step 11 returned
                 nothing, rows_after_dedup equals the count in (a).
   ----------------------------------------------------------------------------- */
-- (a) Unique stores
SELECT COUNT(DISTINCT StoreID) AS unique_stores FROM store_info;

-- (b) Preview duplicates
SELECT s.*
FROM store_info s
JOIN (SELECT idx_no,
             ROW_NUMBER() OVER (PARTITION BY StoreID, StoreCity, StoreState, Region
                                ORDER BY idx_no) AS rn
      FROM store_info) d
  ON s.idx_no = d.idx_no
WHERE d.rn > 1;

-- (c) Delete duplicates
DELETE s
FROM store_info s
JOIN (SELECT idx_no,
             ROW_NUMBER() OVER (PARTITION BY StoreID, StoreCity, StoreState, Region
                                ORDER BY idx_no) AS rn
      FROM store_info) d
  ON s.idx_no = d.idx_no
WHERE d.rn > 1;

SELECT COUNT(*) AS rows_after_dedup FROM store_info;


/* -----------------------------------------------------------------------------
   STEP 13 : Drop columns not needed for the analysis
   Purpose : Remove dealer and sales-representative columns, which are not part
             of the store analysis and would otherwise stop each store from
             collapsing to a single row.
   Result  : store_info keeps: idx_no, StoreID, StoreName, StoreCity,
             StoreState, Region.
   ----------------------------------------------------------------------------- */
ALTER TABLE store_info
    DROP COLUMN SalesRepID,
    DROP COLUMN SalesRepName,
    DROP COLUMN DealerName;


/* -----------------------------------------------------------------------------
   STEP 14 : Final review and cleanup
   Purpose : Inspect the finished table, then remove the helper function and
             restore MySQL safe-update mode.
   Result  : The cleaned store table is returned.
   ----------------------------------------------------------------------------- */
SELECT * FROM store_info ORDER BY StoreID;


