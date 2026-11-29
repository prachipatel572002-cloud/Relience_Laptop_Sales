/* =============================================================================
   PROJECT     : Reliance Laptop Sales - Customer Data Cleaning
   FILE        : customer_data_cleaning.sql
   DATABASE    : MySQL 8.0+  (uses REGEXP_REPLACE and window functions)
   SOURCE      : relience_laptop.relience   (raw transactional sales table)
   OUTPUT      : relience_laptop.cust_info  (clean customer dimension table)*/

USE relience_laptop;

/* -----------------------------------------------------------------------------
   STEP 1 : Create the working table
   Purpose : Copy only the customer-related columns from the raw table into a
             new table, so the raw data stays untouched and every cleaning
             step is applied to a copy. DROP IF EXISTS makes the script
             safely re-runnable.
   Result  : Table cust_info exists with 12 columns and one row per source row.
   ----------------------------------------------------------------------------- */
DROP TABLE IF EXISTS cust_info;

CREATE TABLE cust_info AS
SELECT idx_no,
       CustomerID,
       CustomerName,
       Gender,
       Age,
       City,
       State,
       Pincode,
       CustomerEmail,
       CustomerAddress,
       CustomerPhone,
       CustomerSegment
FROM relience;


/* -----------------------------------------------------------------------------
   STEP 2 : Verify table structure
   Purpose : Confirm the number of columns that were created.
   Result  : A single value, total_columns = 12.
   ----------------------------------------------------------------------------- */
SELECT COUNT(*) AS total_columns
FROM information_schema.columns
WHERE table_schema = 'relience_laptop'
  AND table_name   = 'cust_info';


/* -----------------------------------------------------------------------------
   STEP 3 : Convert blank strings to NULL and trim whitespace
   Purpose : Blank values ('' or spaces only) are "hidden" missing values that
             COUNT / AVG / IS NULL checks cannot see. This step trims every
             column, collapses repeated inner spaces (Pincode, Phone, Address),
             lower-cases emails and converts empty strings to NULL.
   Result  : All blank values are now real NULLs; text columns have no leading,
             trailing or duplicated spaces.
   ----------------------------------------------------------------------------- */
UPDATE cust_info
SET Age             = NULLIF(TRIM(Age), ''),
    City            = NULLIF(TRIM(City), ''),
    State           = NULLIF(TRIM(State), ''),
    CustomerID      = NULLIF(TRIM(CustomerID), ''),
    CustomerName    = NULLIF(TRIM(CustomerName), ''),
    Gender          = NULLIF(TRIM(Gender), ''),
    CustomerSegment = NULLIF(TRIM(CustomerSegment), ''),
    Pincode         = NULLIF(TRIM(REGEXP_REPLACE(Pincode, ' +', ' ')), ''),
    CustomerEmail   = NULLIF(LOWER(TRIM(CustomerEmail)), ''),
    CustomerPhone   = NULLIF(TRIM(REGEXP_REPLACE(CustomerPhone, ' +', ' ')), ''),
    CustomerAddress = NULLIF(TRIM(REGEXP_REPLACE(CustomerAddress, ' +', ' ')), '');


/* -----------------------------------------------------------------------------
   STEP 4 : Validate that no blanks remain
   Purpose : Quality check for Step 3. Counts rows in which ANY column is still
             an empty string.
   Result  : Expected value = 0.
   ----------------------------------------------------------------------------- */
SELECT COUNT(*) AS rows_with_blank_values
FROM cust_info
WHERE Age             = ''
   OR City            = ''
   OR State           = ''
   OR Gender          = ''
   OR CustomerID      = ''
   OR CustomerName    = ''
   OR CustomerSegment = ''
   OR Pincode         = ''
   OR CustomerEmail   = ''
   OR CustomerPhone   = ''
   OR CustomerAddress = '';


/* -----------------------------------------------------------------------------
   STEP 5 : Profile missing data
   Purpose : Measure the percentage of NULLs in the key columns to decide which
             columns need imputation or can be left as they are.
   Result  : One row showing the NULL percentage (2 decimals) for CustomerID,
             CustomerName, Age, Gender, City, State and CustomerSegment.
   ----------------------------------------------------------------------------- */
SELECT
    ROUND(SUM(CustomerID      IS NULL) * 100 / COUNT(*), 2) AS null_pct_customer_id,
    ROUND(SUM(CustomerName    IS NULL) * 100 / COUNT(*), 2) AS null_pct_customer_name,
    ROUND(SUM(Age             IS NULL) * 100 / COUNT(*), 2) AS null_pct_age,
    ROUND(SUM(Gender          IS NULL) * 100 / COUNT(*), 2) AS null_pct_gender,
    ROUND(SUM(City            IS NULL) * 100 / COUNT(*), 2) AS null_pct_city,
    ROUND(SUM(State           IS NULL) * 100 / COUNT(*), 2) AS null_pct_state,
    ROUND(SUM(CustomerSegment IS NULL) * 100 / COUNT(*), 2) AS null_pct_segment
FROM cust_info;


/* -----------------------------------------------------------------------------
   STEP 6 : Standardise Gender
   Purpose : The column contains inconsistent labels (F, f, Female, M, Male...).
             First inspect the distinct values, then map them to two
             standard labels. UPPER() makes the match independent of the
             database collation.
   Result  : Gender contains only 'Female', 'Male' (or any other unexpected
             value, kept trimmed, so it can be reviewed) and NULL.
   ----------------------------------------------------------------------------- */
SELECT DISTINCT Gender FROM cust_info;                    -- before

UPDATE cust_info
SET Gender = CASE
                 WHEN UPPER(TRIM(Gender)) IN ('F', 'FEMALE') THEN 'Female'
                 WHEN UPPER(TRIM(Gender)) IN ('M', 'MALE')   THEN 'Male'
                 ELSE TRIM(Gender)
             END;

SELECT DISTINCT Gender FROM cust_info;                    -- after


/* -----------------------------------------------------------------------------
   STEP 7 : Standardise Customer Segment
   Purpose : Merge different spellings of the same segment into three clean
             categories:  New | Returning | Premium.
   Result  : CustomerSegment contains only 'New', 'Returning', 'Premium'
             (plus NULL and any unmapped value, which stays visible for review).
   ----------------------------------------------------------------------------- */
UPDATE cust_info
SET CustomerSegment = CASE
        WHEN LOWER(TRIM(CustomerSegment)) IN ('new customer', 'new')
            THEN 'New'
        WHEN LOWER(TRIM(CustomerSegment)) IN ('repeat', 'returning')
            THEN 'Returning'
        WHEN LOWER(TRIM(CustomerSegment)) IN ('premium', 'relience one member', 'reliance one member')
            THEN 'Premium'
        ELSE TRIM(CustomerSegment)
    END;

SELECT DISTINCT CustomerSegment FROM cust_info;           -- verify


/* -----------------------------------------------------------------------------
   STEP 8 : Clean Customer Name
   Purpose : (a) Find names containing characters other than letters and spaces
             (digits, symbols, punctuation).
             (b) Replace those characters with a space, collapse repeated
             spaces and trim.
   Result  : (a) Lists the dirty names.
             (b) CustomerName contains only letters and single spaces.
             Note: apostrophes/hyphens are replaced too (O'Brien -> O Brien).
   ----------------------------------------------------------------------------- */
SELECT CustomerName AS customer_name_with_special_chars
FROM cust_info
WHERE CustomerName REGEXP '[^a-zA-Z ]';

UPDATE cust_info
SET CustomerName = TRIM(REGEXP_REPLACE(REGEXP_REPLACE(CustomerName, '[^A-Za-z ]', ' '), ' +', ' '))
WHERE CustomerName IS NOT NULL;

SELECT CustomerName FROM cust_info LIMIT 20;              -- spot check


/* -----------------------------------------------------------------------------
   STEP 9 : Expand State abbreviations
   Purpose : Some rows store a state code (e.g. 'MH', 'UP'). Convert every
             code to its full state name so the column uses one format.
   Result  : State holds full names such as 'Maharashtra', 'Uttar Pradesh';
             values that are not codes are only trimmed.
   ----------------------------------------------------------------------------- */
UPDATE cust_info
SET State = CASE UPPER(TRIM(State))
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
                ELSE TRIM(State)
            END;


/* -----------------------------------------------------------------------------
   STEP 10 : Standardise capitalisation of State and City
   Purpose : Make 'DELHI', 'delhi' and 'Delhi' identical. A helper function
             capitalises the first letter of EVERY word (so 'madhya pradesh'
             becomes 'Madhya Pradesh', not 'Madhya pradesh'). The function is
             removed again at the end of the script.
   Result  : State and City are in Proper Case, e.g. 'New Delhi', 'Tamil Nadu'.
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

UPDATE cust_info
SET State = fn_proper_case(State),
    City  = fn_proper_case(City);


/* -----------------------------------------------------------------------------
   STEP 11 : Fix City / State inconsistencies
   Purpose : The same city sometimes appears with different states. The state
             that occurs most often for a city is treated as the correct one.
             (a) Count every City + State combination.
             (b) Preview rows whose state differs from the most frequent state.
             (c) Update those rows.
   Result  : (a) Frequency table of City/State pairs.
             (b) List of rows to be corrected (Current_State vs Expected_State).
             (c) Every city is assigned to exactly one state.
             Caveat: a few Indian city names exist in more than one state
             (e.g. Aurangabad); review the preview in (b) before running (c).
   ----------------------------------------------------------------------------- */
-- (a) City / State frequency
SELECT City, State, COUNT(*) AS total
FROM cust_info
WHERE City IS NOT NULL AND State IS NOT NULL
GROUP BY City, State
ORDER BY City, total DESC;

-- (b) Preview of mismatches
SELECT c.City, c.State AS current_state, m.State AS expected_state
FROM cust_info c
JOIN (SELECT City, State,
             ROW_NUMBER() OVER (PARTITION BY City ORDER BY COUNT(*) DESC, State) AS rn
      FROM cust_info
      WHERE City IS NOT NULL AND State IS NOT NULL
      GROUP BY City, State) m
  ON c.City = m.City
WHERE m.rn = 1
  AND c.State <> m.State;

-- (c) Apply the correction
UPDATE cust_info c
JOIN (SELECT City, State,
             ROW_NUMBER() OVER (PARTITION BY City ORDER BY COUNT(*) DESC, State) AS rn
      FROM cust_info
      WHERE City IS NOT NULL AND State IS NOT NULL
      GROUP BY City, State) m
  ON c.City = m.City
SET c.State = m.State
WHERE m.rn = 1;


/* -----------------------------------------------------------------------------
   STEP 12 : Fill missing City using the same CustomerID
   Purpose : A customer may have a NULL city on one purchase row but a valid
             city on another. Copy the known city to the rows where it is
             missing.
   Result  : (a) Preview of old (NULL) vs new city per CustomerID.
             (b) NULL cities are filled wherever the customer has a known city.
             (c) Remaining NULL cities = customers with no city on any row.
   ----------------------------------------------------------------------------- */
-- (a) Preview
SELECT s.CustomerID, s.City AS old_city, t.valid_city AS new_city
FROM cust_info s
JOIN (SELECT CustomerID, MAX(City) AS valid_city
      FROM cust_info
      WHERE City IS NOT NULL
      GROUP BY CustomerID) t
  ON s.CustomerID = t.CustomerID
WHERE s.City IS NULL;

-- (b) Apply
UPDATE cust_info s
JOIN (SELECT CustomerID, MAX(City) AS valid_city
      FROM cust_info
      WHERE City IS NOT NULL
      GROUP BY CustomerID) t
  ON s.CustomerID = t.CustomerID
SET s.City = t.valid_city
WHERE s.City IS NULL;

-- (c) Remaining NULL cities
SELECT COUNT(*) AS remaining_null_city
FROM cust_info
WHERE City IS NULL;


/* -----------------------------------------------------------------------------
   STEP 13 : Clean the Age column
   ----------------------------------------------------------------------------- */

/* 13a. Round decimal ages
   Purpose : Ages such as 27.5 are not valid whole years.
   Result  : Every non-null Age is a whole number. */
UPDATE cust_info
SET Age = ROUND(Age)
WHERE Age LIKE '%.%';

/* 13b. Remove unrealistic ages
   Purpose : Treat ages under 15 or over 70 as data-entry errors. First look at
             the affected values, then set them to NULL so they can be
             re-filled in the next steps.
   Result  : Age is NULL for all values < 15 or > 70. */
SELECT Age FROM cust_info WHERE Age < 15 OR Age > 70;

UPDATE cust_info
SET Age = NULL
WHERE Age < 15 OR Age > 70;

/* 13c. Back-fill Age from the same customer's other records
   Purpose : A customer may have a missing age on one row but a valid one on
             another. A temporary table stores ONE age per CustomerID (the
             most frequent one) and is used to fill the missing values.
   Result  : NULL ages are filled wherever the customer has a valid age. */
DROP TEMPORARY TABLE IF EXISTS tmp_customer_age;

CREATE TEMPORARY TABLE tmp_customer_age AS
SELECT CustomerID, Age
FROM (SELECT CustomerID,
             Age,
             ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY COUNT(*) DESC, Age) AS rn
      FROM cust_info
      WHERE Age IS NOT NULL
        AND CustomerID IS NOT NULL
      GROUP BY CustomerID, Age) ranked
WHERE rn = 1;

ALTER TABLE tmp_customer_age ADD INDEX idx_customer (CustomerID);

UPDATE cust_info c
JOIN tmp_customer_age t ON c.CustomerID = t.CustomerID
SET c.Age = t.Age
WHERE c.Age IS NULL;

DROP TEMPORARY TABLE tmp_customer_age;

/* 13d. Check remaining NULL ages
   Purpose : See how many ages could not be recovered from other records.
   Result  : A list of CustomerIDs (and count) that still have NULL Age. */
SELECT CustomerID, Age FROM cust_info WHERE Age IS NULL;
SELECT COUNT(*) AS remaining_null_age FROM cust_info WHERE Age IS NULL;

/* 13e. Impute remaining NULL ages with the average age
   Purpose : Fill the leftover NULLs with the rounded average age of all
             customers so no record is lost. (Mean imputation is a simple
             choice; it slightly reduces the age variance.)
   Result  : Age has no NULL values. */
UPDATE cust_info
SET Age = (SELECT ROUND(avg_age)
           FROM (SELECT AVG(Age) AS avg_age FROM cust_info) AS t)
WHERE Age IS NULL;

/* 13f. Create the AgeGroup column
   Purpose : Group ages into segments for easier analysis.
             15-35 = Young Adult | 36-59 = Adult | 60+ = Senior
   Result  : New column AgeGroup placed right after Age, populated for every
             row. */
ALTER TABLE cust_info
ADD COLUMN AgeGroup VARCHAR(50) AFTER Age;

UPDATE cust_info
SET AgeGroup = CASE
                   WHEN Age BETWEEN 15 AND 35 THEN 'Young Adult'
                   WHEN Age BETWEEN 36 AND 59 THEN 'Adult'
                   WHEN Age >= 60             THEN 'Senior'
               END;

SELECT Age, AgeGroup, COUNT(*) AS customers
FROM cust_info
GROUP BY Age, AgeGroup
ORDER BY Age;


/* -----------------------------------------------------------------------------
   STEP 14 : Remove duplicate records
   Purpose : The source holds one row per purchase, so the same customer
             appears many times. Rows are treated as duplicates when
             CustomerID, Gender, Age and CustomerSegment are identical; the
             row with the lowest idx_no is kept.
             (a) Count distinct customers.
             (b) Preview the rows that will be deleted.
             (c) Delete them.
   Result  : (a) Number of unique CustomerIDs.
             (b) The duplicate rows (rn > 1).
             (c) cust_info holds one row per unique attribute combination.
             Note: to keep strictly ONE row per CustomerID, remove Gender, Age
             and CustomerSegment from the PARTITION BY lists below.
   ----------------------------------------------------------------------------- */
-- (a) Unique customers
SELECT COUNT(DISTINCT CustomerID) AS unique_customers FROM cust_info;

-- (b) Preview duplicates
SELECT c.*
FROM cust_info c
JOIN (SELECT idx_no,
             ROW_NUMBER() OVER (PARTITION BY CustomerID, Gender, Age, CustomerSegment
                                ORDER BY idx_no) AS rn
      FROM cust_info) d
  ON c.idx_no = d.idx_no
WHERE d.rn > 1;

-- (c) Delete duplicates
DELETE c
FROM cust_info c
JOIN (SELECT idx_no,
             ROW_NUMBER() OVER (PARTITION BY CustomerID, Gender, Age, CustomerSegment
                                ORDER BY idx_no) AS rn
      FROM cust_info) d
  ON c.idx_no = d.idx_no
WHERE d.rn > 1;

SELECT COUNT(*) AS rows_after_dedup FROM cust_info;


/* -----------------------------------------------------------------------------
   STEP 15 : (OPTIONAL) Pincode and Email validation
   Purpose : Data-quality checks for Pincode and Email. They are commented out
             because these columns are dropped in Step 16 and are not needed
             for the analysis. Uncomment them if you want to keep the columns.
   Result  : Pincode - lists / nulls out pincodes that are not 6 digits.
             Email   - lists invalid emails and previews a corrected version
                       (spaces removed, missing '@' or domain repaired,
                       domain lower-cased).
   ----------------------------------------------------------------------------- */
/*
-- Pincode: must be exactly 6 digits
SELECT Pincode FROM cust_info WHERE Pincode NOT REGEXP '^[0-9]{6}$';

UPDATE cust_info
SET Pincode = NULL
WHERE Pincode NOT REGEXP '^[0-9]{6}$';

-- Email: list invalid addresses
SELECT CustomerEmail, CustomerName
FROM cust_info
WHERE CustomerEmail IS NOT NULL
  AND CustomerEmail NOT REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$';

-- Email: preview corrections
SELECT CustomerEmail AS current_email,
       CASE
           WHEN CustomerEmail LIKE '% %'
               THEN REPLACE(TRIM(CustomerEmail), ' ', '')
           WHEN CustomerEmail LIKE '%gmail.com' AND CustomerEmail NOT LIKE '%@%'
               THEN REPLACE(CustomerEmail, 'gmail.com', '@gmail.com')
           WHEN CustomerEmail LIKE '%@'
               THEN CONCAT(CustomerEmail, 'gmail.com')
           ELSE TRIM(CustomerEmail)
       END AS corrected_email
FROM cust_info
WHERE CustomerEmail IS NOT NULL;
*/


/* -----------------------------------------------------------------------------
   STEP 16 : Drop sensitive columns and enforce data types
   Purpose : (a) Remove personal contact data (email, phone, address, pincode)
             that is not required for analysis - good practice for privacy.
             (b) Set explicit data types so the table is analysis-ready.
   Result  : cust_info keeps: idx_no, CustomerID, CustomerName, Gender, Age,
             AgeGroup, City, State, CustomerSegment with proper types
             (Age = INT, text columns = VARCHAR).
   ----------------------------------------------------------------------------- */
ALTER TABLE cust_info
    DROP COLUMN CustomerEmail,
    DROP COLUMN CustomerPhone,
    DROP COLUMN CustomerAddress,
    DROP COLUMN Pincode;

ALTER TABLE cust_info
    MODIFY COLUMN CustomerID      VARCHAR(100),
    MODIFY COLUMN CustomerName    VARCHAR(100),
    MODIFY COLUMN Gender          VARCHAR(20),
    MODIFY COLUMN Age             INT,
    MODIFY COLUMN City            VARCHAR(100),
    MODIFY COLUMN State           VARCHAR(100),
    MODIFY COLUMN CustomerSegment VARCHAR(50);


/* -----------------------------------------------------------------------------
   STEP 17 : Final review and cleanup
   Purpose : Inspect the finished table, then remove the helper function and
             restore MySQL safe-update mode.
   Result  : The cleaned customer table is returned (first 20 rows shown).
   ----------------------------------------------------------------------------- */
SELECT * FROM cust_info LIMIT 20;


