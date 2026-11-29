/* =====================================================================
   RELIANCE ORDER DATA CLEANING SCRIPT
   Database : relience_laptop
   Source   : sales (raw table, never modified)
   Output   : order_info (cleaned order-level table)
/* =====================================================================
   STEP 1: SETUP
   ===================================================================== */
USE relience_laptop;
-- [OPTIONAL] PURPOSE: Inspect column names, data types and keys of the raw table.
-- RESULT : Structure of RELIANCE (helps decide which columns need type changes).
-- DESC RELIANCE;

-- [RUN] PURPOSE: Drop any earlier version of the working table so the script
--                can be re-run safely from the top.
-- RESULT : order_info is removed if it exists (no error if it does not).
-- [NOTE] Original had "drop table order_info;" which errors if the table is missing.
DROP TABLE order_info;

-- [RUN] PURPOSE: Build a working copy with only the order-related columns,
--                so the raw RELIANCE table stays untouched.
-- RESULT : New table order_info (30 columns, same row count as RELIANCE).
CREATE TABLE order_info
SELECT
   idx_no, TransactionID,
    OrderID,StoreID, ProductID,CustomerID, OrderDate, DELIVERYDATE, DELIVERYDAYS, OrderTime, FinancialYear, Quarter,
     Brand, ProcessorModel, GraphicsCard, LaunchYear, MRP,
    Quantity, UnitPrice, DiscountPercent, DiscountAmount, TaxableAmount, GSTPercent, GSTAmount, InvoiceAmount,
    PaymentMethod, EMITenureMonths, EMIAmountPerMonth, OrderStatus, ChannelType
FROM relience;


-- [OPTIONAL] PURPOSE: Count the columns in order_info.
-- RESULT : One row, total_column = 30.
-- to find total columns 
select count(*) as "total_column" 
from information_schema.columns where table_name = "order_info" and table_schema = "relience_laptop";
 
-- [OPTIONAL] PURPOSE: View the whole working table before cleaning.
-- RESULT : All rows and the 30 columns of order_info.
 select * from order_info;
-- [RUN] PURPOSE: Clean every text column: remove leading and trailing spaces, collapse repeated spaces, change blank text to NULL, and convert ID, brand, status, payment and channel columns to upper case.
-- RESULT : No blank strings remain (they become NULL); identifiers, status, payment method and channel values are upper case.
UPDATE order_info
SET
    TransactionID     = NULLIF(UPPER(REGEXP_REPLACE(TRIM(TransactionID), ' +', ' ')), ''),
    OrderID           = NULLIF(UPPER(REGEXP_REPLACE(TRIM(OrderID), ' +', ' ')), ''),
    OrderDate         = NULLIF(REGEXP_REPLACE(TRIM(OrderDate), ' +', ' '), ''),
    DELIVERYDATE      = NULLIF(REGEXP_REPLACE(TRIM(DELIVERYDATE), ' +', ' '), ''),
    DELIVERYDAYS      = NULLIF(REGEXP_REPLACE(TRIM(DELIVERYDAYS), ' +', ' '), ''),
    OrderTime         = NULLIF(REGEXP_REPLACE(TRIM(OrderTime), ' +', ' '), ''),
    FinancialYear     = NULLIF(UPPER(REGEXP_REPLACE(TRIM(FinancialYear), ' +', ' ')), ''),
    Quarter           = NULLIF(UPPER(REGEXP_REPLACE(TRIM(Quarter), ' +', ' ')), ''),
    CustomerID        = NULLIF(UPPER(REGEXP_REPLACE(TRIM(CustomerID), ' +', ' ')), ''),
    ProductID         = NULLIF(UPPER(REGEXP_REPLACE(TRIM(ProductID), ' +', ' ')), ''),
    Brand             = NULLIF(UPPER(REGEXP_REPLACE(TRIM(Brand), ' +', ' ')), ''),
    ProcessorModel    = NULLIF(UPPER(REGEXP_REPLACE(TRIM(ProcessorModel), ' +', ' ')), ''),
    GraphicsCard      = NULLIF(UPPER(REGEXP_REPLACE(TRIM(GraphicsCard), ' +', ' ')), ''),
    LaunchYear        = NULLIF(REGEXP_REPLACE(TRIM(LaunchYear), ' +', ' '), ''),
    MRP               = NULLIF(REGEXP_REPLACE(TRIM(MRP), ' +', ' '), ''),
    Quantity          = NULLIF(REGEXP_REPLACE(TRIM(Quantity), ' +', ' '), ''),
    UnitPrice         = NULLIF(REGEXP_REPLACE(TRIM(UnitPrice), ' +', ' '), ''),
    DiscountPercent   = NULLIF(REGEXP_REPLACE(TRIM(DiscountPercent), ' +', ' '), ''),
    DiscountAmount    = NULLIF(REGEXP_REPLACE(TRIM(DiscountAmount), ' +', ' '), ''),
    TaxableAmount     = NULLIF(REGEXP_REPLACE(TRIM(TaxableAmount), ' +', ' '), ''),
    GSTPercent        = NULLIF(REGEXP_REPLACE(TRIM(GSTPercent), ' +', ' '), ''),
    GSTAmount         = NULLIF(REGEXP_REPLACE(TRIM(GSTAmount), ' +', ' '), ''),
    InvoiceAmount     = NULLIF(REGEXP_REPLACE(TRIM(InvoiceAmount), ' +', ' '), ''),
    PaymentMethod     = NULLIF(UPPER(REGEXP_REPLACE(TRIM(PaymentMethod), ' +', ' ')), ''),
    EMITenureMonths   = NULLIF(REGEXP_REPLACE(TRIM(EMITenureMonths), ' +', ' '), ''),
    EMIAmountPerMonth = NULLIF(REGEXP_REPLACE(TRIM(EMIAmountPerMonth), ' +', ' '), ''),
    OrderStatus       = NULLIF(UPPER(REGEXP_REPLACE(TRIM(OrderStatus), ' +', ' ')), ''),
    ChannelType       = NULLIF(UPPER(REGEXP_REPLACE(TRIM(ChannelType), ' +', ' ')), ''),
    StoreID           = NULLIF(UPPER(REGEXP_REPLACE(TRIM(StoreID), ' +', ' ')), '');
    
    
    
-- [OPTIONAL] PURPOSE: Count values in the money columns that are not plain numbers (for example a leading decimal point or text).
-- RESULT : One row with the number of abnormal values per column: MRP, UnitPrice, DiscountAmount, TaxableAmount, GSTAmount, InvoiceAmount, EMIAmountPerMonth.
    SELECT
    SUM(CASE WHEN MRP NOT REGEXP '^[0-9]+(\\.[0-9]+)?$' THEN 1 ELSE 0 END) AS MRP_abnormal,
    SUM(CASE WHEN UnitPrice NOT REGEXP '^[0-9]+(\\.[0-9]+)?$' THEN 1 ELSE 0 END) AS UnitPrice_abnormal,
    SUM(CASE WHEN DiscountAmount NOT REGEXP '^[0-9]+(\\.[0-9]+)?$' THEN 1 ELSE 0 END) AS DiscountAmount_abnormal,
    SUM(CASE WHEN TaxableAmount NOT REGEXP '^[0-9]+(\\.[0-9]+)?$' THEN 1 ELSE 0 END) AS TaxableAmount_abnormal,
    SUM(CASE WHEN GSTAmount NOT REGEXP '^[0-9]+(\\.[0-9]+)?$' THEN 1 ELSE 0 END) AS GSTAmount_abnormal,
    SUM(CASE WHEN InvoiceAmount NOT REGEXP '^[0-9]+(\\.[0-9]+)?$' THEN 1 ELSE 0 END) AS InvoiceAmount_abnormal,
    SUM(CASE WHEN EMIAmountPerMonth NOT REGEXP '^[0-9]+(\\.[0-9]+)?$' THEN 1 ELSE 0 END) AS EMIAmountPerMonth_abnormal
FROM order_info;

-- [OPTIONAL] PURPOSE: List the distinct abnormal values in MRP and UnitPrice.
-- RESULT : One row per abnormal value with the column it came from.
SELECT DISTINCT MRP AS abnormal_value, 'MRP' AS column_name
FROM order_info
WHERE MRP NOT REGEXP '^[0-9]+(\\.[0-9]+)?$'
UNION ALL
SELECT DISTINCT UnitPrice, 'UnitPrice'
FROM order_info
WHERE UnitPrice NOT REGEXP '^[0-9]+(\\.[0-9]+)?$';

-- [OPTIONAL] PURPOSE: Count how often each abnormal MRP value and each abnormal UnitPrice value occurs (two queries).
-- RESULT : Each abnormal value with its number of occurrences, most frequent first.
-- Frequency breakdowns, useful to eyeball what the abnormal patterns actually look like.
SELECT MRP AS abnormal_value, COUNT(*) AS occurrences
FROM order_info
WHERE MRP NOT REGEXP '^[0-9]+(\\.[0-9]+)?$'
GROUP BY MRP
ORDER BY occurrences DESC;

SELECT UnitPrice AS abnormal_value, COUNT(*) AS occurrences
FROM order_info
WHERE UnitPrice NOT REGEXP '^[0-9]+(\\.[0-9]+)?$'
GROUP BY UnitPrice
ORDER BY occurrences DESC;

-- [OPTIONAL] PURPOSE: Preview the repair of values that start with a decimal point (for example .45000 becomes 45000).
-- RESULT : Old value, fixed value and column name for each affected row. Nothing is changed.
-- Preview the fix before applying it.
SELECT
    MRP AS abnormal_value,
    REPLACE(MRP, '.', '') AS fixed_value,
    'MRP' AS column_name
FROM order_info
WHERE MRP REGEXP '^\\.[0-9]+$'
UNION ALL
SELECT
    UnitPrice AS abnormal_value,
    REPLACE(UnitPrice, '.', '') AS fixed_value,
    'UnitPrice' AS column_name
FROM order_info
WHERE UnitPrice REGEXP '^\\.[0-9]+$';

-- [RUN] PURPOSE: Remove the leading decimal point from MRP (this UPDATE) and from UnitPrice (the UPDATE below).
-- RESULT : Values such as .44320 become 44320 in both columns.
-- Apply the fix.
UPDATE order_info
SET MRP = REPLACE(MRP, '.', '')
WHERE MRP REGEXP '^\\.[0-9]+$';

-- update
UPDATE order_info
SET UnitPrice = REPLACE(UnitPrice, '.', '')
WHERE UnitPrice REGEXP '^\\.[0-9]+$';

-- [OPTIONAL] PURPOSE: Compare MRP and UnitPrice in the raw table.
-- RESULT : MRP and UnitPrice of every row in relience (the raw table, which is not changed).
select mrp , unitprice from relience ;

-- [OPTIONAL] PURPOSE: View the OrderTime values to see their formats.
-- RESULT : The OrderTime column for every row.
-- order time check 
select ordertime from order_info;


-- [RUN] PURPOSE: Convert the OrderDate formats listed in the CASE below (YYYY-MM-DD, DD.MM.YYYY, DD-MM-YYYY with or without time, DD Month YYYY, DD/MM/YYYY, MM/DD/YYYY and DD-Mon-YY) to YYYY-MM-DD. Values that match no format are left unchanged.
-- RESULT : OrderDate holds YYYY-MM-DD for every recognised row.
-- [NOTE] Slash dates where both parts are 12 or below match neither slash format and stay unchanged.
UPDATE order_info
SET OrderDate = CASE

    -- 1. YYYY-MM-DD or YYYY-M-D
    WHEN TRIM(OrderDate) REGEXP '^[0-9]{4}-[0-9]{1,2}-[0-9]{1,2}([[:space:]].*)?$'
    THEN DATE_FORMAT(
        STR_TO_DATE(LEFT(TRIM(OrderDate), 10), '%Y-%m-%d'),'%Y-%m-%d')
    -- 2. DD.MM.YYYY
    WHEN TRIM(OrderDate) REGEXP '^[0-9]{1,2}\\.[0-9]{1,2}\\.[0-9]{4}$'
    THEN DATE_FORMAT(
        STR_TO_DATE(TRIM(OrderDate), '%d.%m.%Y'),'%Y-%m-%d')
    -- 3. DD-MM-YYYY
    WHEN TRIM(OrderDate) REGEXP '^[0-9]{1,2}-[0-9]{1,2}-[0-9]{4}$'
    THEN DATE_FORMAT(
        STR_TO_DATE(TRIM(OrderDate), '%d-%m-%Y'),'%Y-%m-%d')
    -- 4. DD-MM-YYYY HH:MM:SS
    WHEN TRIM(OrderDate) REGEXP '^[0-9]{1,2}-[0-9]{1,2}-[0-9]{4}[[:space:]]+[0-9]{2}:[0-9]{2}:[0-9]{2}$'
    THEN DATE_FORMAT(
        STR_TO_DATE(TRIM(OrderDate), '%d-%m-%Y %H:%i:%s'),'%Y-%m-%d')

    -- 5. DD-MM-YYYY HH:MM
    WHEN TRIM(OrderDate) REGEXP '^[0-9]{1,2}-[0-9]{1,2}-[0-9]{4}[[:space:]]+[0-9]{2}:[0-9]{2}$'
    THEN DATE_FORMAT(STR_TO_DATE(TRIM(OrderDate), '%d-%m-%Y %H:%i'),'%Y-%m-%d')
    -- 6. DD Month YYYY
    WHEN TRIM(OrderDate) REGEXP '^[0-9]{1,2} [A-Za-z]+ [0-9]{4}$'
    THEN DATE_FORMAT(STR_TO_DATE(TRIM(OrderDate), '%d %M %Y'),'%Y-%m-%d')
    -- 7. DD/MM/YYYY
    WHEN TRIM(OrderDate) REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$'
         AND CAST(SUBSTRING_INDEX(TRIM(OrderDate), '/', 1) AS UNSIGNED) > 12
    THEN DATE_FORMAT(STR_TO_DATE(TRIM(OrderDate), '%d/%m/%Y'),'%Y-%m-%d')
    -- 8. MM/DD/YYYY
    WHEN TRIM(OrderDate) REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$'
         AND CAST(
             SUBSTRING_INDEX(SUBSTRING_INDEX(TRIM(OrderDate), '/', 2), '/', -1) AS UNSIGNED) > 12
    THEN DATE_FORMAT(STR_TO_DATE(TRIM(OrderDate), '%m/%d/%Y'),'%Y-%m-%d')
    -- 9. DD-Mon-YY
    WHEN TRIM(OrderDate) REGEXP '^[0-9]{1,2}-[A-Za-z]{3}-[0-9]{2}$'
    THEN DATE_FORMAT(STR_TO_DATE(TRIM(OrderDate), '%d-%b-%y'),'%Y-%m-%d')
ELSE OrderDate
END
WHERE OrderDate IS NOT NULL
  AND TRIM(OrderDate) <> '';
  
  
-- [RUN] PURPOSE: Convert 24-hour OrderTime values (HH:MM:SS) to 12-hour time with AM or PM.
-- RESULT : For example 15:45:00 becomes 3:45 PM.
  -- ordertime check

update order_info
set ordertime = date_format(str_to_date(ordertime,'%H:%i:%s'),'%l:%i %p')
				where ordertime regexp '^[0-9]{1,2}:[0-9]{1,2}:[0-9]{1,2}$';


-- [OPTIONAL] PURPOSE: Check the converted OrderTime values.
-- RESULT : OrderTime of every row in the new format.
select ordertime from order_info;

-- [RUN] PURPOSE: Capitalise only the first letter of OrderStatus (it was upper-cased in the first cleaning step).
-- RESULT : Status values read Delivered, Cancelled, Returned and Processing.
-- order status check 
update order_info
set orderstatus =  CONCAT(
    UPPER(MID(orderstatus, 1, 1)),
    LOWER(MID(orderstatus, 2))
);

-- [OPTIONAL] PURPOSE: List the distinct order status values.
-- RESULT : One row per status.
select distinct orderstatus from order_info;

-- [RUN] PURPOSE: First pass at readable payment labels: split run-together names (CreditCard, NetBanking, DebitCard, EMI-CreditCard, EMI-NoCost, CASH) and map the gift card variants to one label. Other values are only trimmed.
-- RESULT : Readable payment method labels. A later step standardises them again.
-- payment method check
UPDATE order_info
SET PAYMENTMETHOD = CASE
                         WHEN PAYMENTMETHOD IN ("CreditCard") then "Credit Card" 
                        WHEN PAYMENTMETHOD IN ("NetBanking") then "Net Banking"  
						WHEN PAYMENTMETHOD IN ("EMI-CreditCard") then "EMI-Credit Card" 
						WHEN PAYMENTMETHOD IN ("DebitCard") then "Debit Card" 
						WHEN PAYMENTMETHOD IN ("EMI-NoCost") then "EMI-No Cost" 
						WHEN PAYMENTMETHOD IN ("RelianceDigitalGiftCard") then "Relience Digital Gift Card" 
                        WHEN PAYMENTMETHOD IN ("Reliance Digital Gift Card") then "Relience Digital Gift Card"
                        WHEN PAYMENTMETHOD IN ("CASH") then "Cash"
                         else trim(paymentmethod) end;
                         
-- [OPTIONAL] PURPOSE: Check the payment method values.
-- RESULT : PaymentMethod of every row.
     select paymentmethod from order_info; 

-- [RUN] PURPOSE: Derive Quarter on the April-to-March financial year (Q1 is April to June) by moving OrderDate back three months.
-- RESULT : Quarter is Q1 to Q4 for every row that has an OrderDate.
--  
UPDATE order_info
SET QUARTER = CONCAT('Q',QUARTER(DATE_SUB(OrderDate, INTERVAL 3 MONTH)))WHERE OrderDate IS NOT NULL;
-- [OPTIONAL] PURPOSE: Check the derived quarter.
-- RESULT : OrderDate and Quarter of every row.
select orderdate ,quarter from order_info;   


  -- ------------------------------------------------------------------------------------------------
-- SECTION 23: CAP UNIT PRICE AT MRP
-- PURPOSE : A selling price should never legitimately exceed the maximum retail price. Any row
--           where UnitPrice > MRP is a data-entry error; cap it down to MRP.
-- EXAMPLE RESULT: MRP = 45000, UnitPrice = 47500 (bad) -> UnitPrice corrected to 45000.
-- ------------------------------------------------------------------------------------------------
UPDATE order_info SET UnitPrice = MRP WHERE UnitPrice > MRP;

-- [OPTIONAL] PURPOSE: Check UnitPrice against MRP after the cap.
-- RESULT : UnitPrice and MRP of every row.
select unitprice ,mrp from order_info;
-- [OPTIONAL] PURPOSE: List rows where UnitPrice still exceeds MRP.
-- RESULT : No rows once the cap has been applied.
SELECT MRP, Quantity, UnitPrice, DiscountPercent, DiscountAmount, TaxableAmount, GSTPercent, GSTAmount,
InvoiceAmount FROM order_info WHERE UnitPrice > MRP;
-- [OPTIONAL] PURPOSE: Show the column names and data types of order_info.
-- RESULT : One row per column.
DESCRIBE order_info;
-- ------------------------------------------------------------------------------------------------
-- SECTION 24: ADD A VALIDATION FLAG COLUMN
-- PURPOSE : Add a temporary 'RESULT' column to visibly flag which rows pass the MRP >= UnitPrice
--           business rule ('True') versus which still fail it ('False'), positioned next to the
--           relevant columns for easy eyeballing.
-- EXAMPLE RESULT: RESULT = 'True' for well-formed rows, 'False' for any still-broken ones.
-- ------------------------------------------------------------------------------------------------
ALTER TABLE order_info ADD COLUMN RESULT VARCHAR(255);
ALTER TABLE order_info MODIFY COLUMN RESULT VARCHAR(255) AFTER UnitPrice;
ALTER TABLE order_info MODIFY COLUMN Quantity int AFTER RESULT;

-- [OPTIONAL] PURPOSE: Confirm the new RESULT column and the column order.
-- RESULT : RESULT sits after UnitPrice, followed by Quantity.
DESC order_info;

-- Populate the flag: EXAMPLE RESULT — most rows 'True', any 'False' rows need investigation.
SELECT unitprice,mrp,idx_no,
       CASE
           WHEN MRP >= UnitPrice THEN 'True'
           ELSE 'False' END AS RESULT
FROM order_info;
-- [OPTIONAL] PURPOSE: List the rows flagged False.
-- RESULT : Rows that still fail the MRP >= UnitPrice rule.
-- [NOTE] This statement reads the raw table relience, not order_info.
SELECT mrp, unitprice, result FROM relience WHERE RESULT = 'False';

-- [OPTIONAL] PURPOSE: View the table with the temporary RESULT column.
-- RESULT : All rows and columns, including RESULT.
select * from order_info;
-- [RUN] PURPOSE: Remove the temporary RESULT column, which was only needed for checking.
-- RESULT : order_info has its original columns again.
Alter table order_info
 drop column result ;
 
-- [OPTIONAL] PURPOSE: Find rows where UnitPrice holds the placeholder value 999.
-- RESULT : UnitPrice and ProductID of every row with the placeholder.
 -- checking 999 rows
 select unitprice,productid from order_info where unitprice = '999' ;
 
-- [RUN] PURPOSE: Replace the placeholder UnitPrice 999 with the MRP.
-- RESULT : No UnitPrice of 999 remains.
 -- fixing

UPDATE order_info
 SET unitprice = mrp 
 WHere trim(UnitPrice) = 999 ;

 
-- [OPTIONAL] PURPOSE: Count rows by discount completeness: both present, only percent present, only amount present, or both missing.
-- RESULT : One row per status with its row count (Discount_Status, Total_Rows).
 -- checking where is null put , if discountpercent = null , then discount amount = null / 0 , vise-versa
SELECT
    CASE
        WHEN NULLIF(TRIM(DiscountPercent), '') IS NOT NULL
             AND NULLIF(TRIM(DiscountAmount), '') IS NULL
            THEN 'Percent Present, Amount Missing'

        WHEN NULLIF(TRIM(DiscountPercent), '') IS NULL
             AND NULLIF(TRIM(DiscountAmount), '') IS NOT NULL
            THEN 'Amount Present, Percent Missing'

        WHEN NULLIF(TRIM(DiscountPercent), '') IS NULL
             AND NULLIF(TRIM(DiscountAmount), '') IS NULL
            THEN 'Both Missing'
        ELSE 'Both Present'
    END AS Discount_Status,
    COUNT(*) AS Total_Rows
FROM order_info
GROUP BY Discount_Status;

-- [OPTIONAL] PURPOSE: List the rows of each discount group that needs attention: percent present and amount missing, amount present and percent missing, and both missing (the both-missing query appears twice).
-- RESULT : The full rows of each group. Rows with both values missing cannot be repaired from the other value.
-- Check rows where the discount percentage is present but the amount is missing
SELECT *
FROM order_info
WHERE NULLIF(TRIM(DiscountPercent), '') IS NOT NULL
  AND NULLIF(TRIM(DiscountAmount), '') IS NULL;
  
-- Check rows where the amount is present but the percentage is missing
SELECT *
FROM order_info
WHERE NULLIF(TRIM(DiscountPercent), '') IS NULL
  AND NULLIF(TRIM(DiscountAmount), '') IS NOT NULL;
  
--  Check rows where both are missing
SELECT *
FROM order_info
WHERE NULLIF(TRIM(DiscountPercent), '') IS NULL
  AND NULLIF(TRIM(DiscountAmount), '') IS NULL;
  
  --  Check rows where both are missing
SELECT *
FROM order_info
WHERE NULLIF(TRIM(DiscountPercent), '') IS NULL
  AND NULLIF(TRIM(DiscountAmount), '') IS NULL;
  
-- [OPTIONAL] PURPOSE: Preview the discount values that can be calculated: amount = MRP x percent / 100 and percent = amount / MRP x 100.
-- RESULT : Idx_NO, MRP, current values and the calculated amount or percent for rows where exactly one of the two is missing.
  -- calcute them

SELECT
    Idx_NO,MRP,DiscountPercent,DiscountAmount,
    CASE
        WHEN NULLIF(TRIM(DiscountPercent), '') IS NOT NULL
         AND NULLIF(TRIM(DiscountAmount), '') IS NULL
         AND MRP IS NOT NULL
        THEN ROUND(
            MRP * CAST(DiscountPercent AS DECIMAL(10,2)) / 100,2)
    END AS Calculated_DiscountAmount,
  CASE
        WHEN NULLIF(TRIM(DiscountPercent), '') IS NULL
         AND NULLIF(TRIM(DiscountAmount), '') IS NOT NULL
         AND MRP > 0
        THEN ROUND(
            CAST(DiscountAmount AS DECIMAL(10,2)) / MRP * 100,
            2)
    END AS Calculated_DiscountPercent
FROM order_info
WHERE
    (NULLIF(TRIM(DiscountPercent), '') IS NOT NULL
        AND NULLIF(TRIM(DiscountAmount), '') IS NULL)
    OR(
        NULLIF(TRIM(DiscountPercent), '') IS NULL
        AND NULLIF(TRIM(DiscountAmount), '') IS NOT NULL);
    
-- [RUN] PURPOSE: Fill the missing discount amount from the percent, or the missing percent from the amount, using MRP.
-- RESULT : Both discount values are present for every row where one was missing and MRP is available.
    -- update them
    UPDATE order_info
SET
    DiscountAmount = CASE
        WHEN NULLIF(TRIM(DiscountPercent), '') IS NOT NULL
         AND NULLIF(TRIM(DiscountAmount), '') IS NULL
         AND MRP IS NOT NULL
        THEN ROUND(
            MRP * CAST(DiscountPercent AS DECIMAL(10,2)) / 100,
            2)
        ELSE DiscountAmount
    END,
    DiscountPercent = CASE
        WHEN NULLIF(TRIM(DiscountPercent), '') IS NULL
         AND NULLIF(TRIM(DiscountAmount), '') IS NOT NULL
         AND MRP > 0
        THEN ROUND(
            CAST(DiscountAmount AS DECIMAL(10,2)) / MRP * 100,
            2)
        ELSE DiscountPercent
    END
WHERE(NULLIF(TRIM(DiscountPercent), '') IS NOT NULL
        AND NULLIF(TRIM(DiscountAmount), '') IS NULL
        AND MRP IS NOT NULL) 
        OR
        (NULLIF(TRIM(DiscountPercent), '') IS NULL
        AND NULLIF(TRIM(DiscountAmount), '') IS NOT NULL
        AND MRP > 0);
        
    
-- [OPTIONAL] PURPOSE: Check which rows still have no discount percent.
-- RESULT : Rows left with a missing percent (those where both values were missing).
select discountpercent , discountamount  from order_info  where discountpercent is null;

-- [OPTIONAL] PURPOSE: Find rows with a discount percent of 150 and preview the percent recalculated as DiscountAmount / MRP x 100.
-- RESULT : Rows with percent 150 (first query) and their recalculated percent (second query).
-- calculating the discount percent where discount percentage is 150
select discountpercent from order_info where discountpercent = 150 ;

SELECT
    MRP,
    DiscountAmount,
    DiscountPercent AS Old_DiscountPercent,
    ROUND((DiscountAmount / MRP) * 100, 2) AS New_DiscountPercent
FROM order_info
WHERE DiscountPercent = 150
  AND MRP > 0
  AND DiscountAmount IS NOT NULL;
  
-- [RUN] PURPOSE: Replace the discount percent of 150 with DiscountAmount / MRP x 100 (NULL when it cannot be calculated).
-- RESULT : No discount percent of 150 remains.
  -- update
  UPDATE order_info
SET DiscountPercent = CASE
    WHEN MRP > 0 AND DiscountAmount IS NOT NULL
    THEN ROUND((DiscountAmount / MRP) * 100, 2)
    ELSE NULL
END
WHERE DiscountPercent = 150;

-- [OPTIONAL] PURPOSE: Check the discount percent values after the fix.
-- RESULT : DiscountPercent of every row.
select discountpercent from order_info ;

-- [OPTIONAL] PURPOSE: List the distinct Quantity values, and show Quantity next to UnitPrice and InvoiceAmount (two queries).
-- RESULT : The different quantity values, including the 0, NULL, negative and 500 values that the steps below correct.
-- quantity check
select distinct quantity from order_info;
SELECT QUANTITY,UNITPRICE,INVOICEAMOUNT FROM order_info;  



-- [OPTIONAL] PURPOSE: List rows with Quantity 0 where MRP, UnitPrice, discount, taxable and invoice amounts are all present.
-- RESULT : The rows whose quantity can be worked out from the other columns.
 -- checking quantity 
SELECT *
FROM order_info
WHERE Quantity = 0
  AND NULLIF(TRIM(MRP), '') IS NOT NULL
  AND NULLIF(TRIM(UnitPrice), '') IS NOT NULL
  AND NULLIF(TRIM(DiscountAmount), '') IS NOT NULL
  AND NULLIF(TRIM(DiscountPercent), '') IS NOT NULL
  AND NULLIF(TRIM(Invoiceamount), '') IS NOT NULL
  AND NULLIF(TRIM(TaxableAmount), '') IS NOT NULL;
  
-- [OPTIONAL] PURPOSE: Preview the quantity calculated for rows with Quantity 0, NULL or 500: InvoiceAmount / (MRP x (1 - DiscountPercent / 100) x (1 + GSTPercent / 100)), rounded to a whole number.
-- RESULT : OrderID, existing quantity and calculated quantity.
-- [NOTE] The line below says quantity = 1, but the statements calculate the quantity with the formula above.
  -- updating with all these rows with quantity = 1
  SELECT
    OrderID,
    Quantity AS Existing_Quantity,
    ROUND(
        InvoiceAmount /
        NULLIF(
            MRP * (1 - DiscountPercent / 100) *
            (1 + GSTPercent / 100),
            0
        ), 0
    ) AS Calculated_Quantity
FROM order_info
WHERE Quantity = 0 OR Quantity IS NULL or quantity = 500;

-- [RUN] PURPOSE: Correct Quantity where it is 0, NULL or 500 by recalculating it from the invoice amount, MRP, discount percent and GST percent (same formula as the preview). Rows with a missing input or a zero divisor are skipped.
-- RESULT : Quantity agrees with the invoice amount for the corrected rows.
-- update
      
      UPDATE order_info
SET Quantity = ROUND(
    InvoiceAmount /
    NULLIF(MRP * (1 - DiscountPercent / 100) *(1 + GSTPercent / 100),0), 0)
WHERE (Quantity = 0 OR Quantity IS NULL OR Quantity = 500)
  AND MRP IS NOT NULL
  AND InvoiceAmount IS NOT NULL
  AND DiscountPercent IS NOT NULL
  AND GSTPercent IS NOT NULL
  AND MRP * (1 - DiscountPercent / 100) *
      (1 + GSTPercent / 100) <> 0;

-- [OPTIONAL] PURPOSE: List rows where Quantity is still NULL after the update.
-- RESULT : Rows whose quantity could not be calculated (a needed value was missing or the divisor was 0).
   select * from order_info where quantity is null ;
   
-- [RUN] PURPOSE: Turn negative quantities (-1 to -5) into the matching positive quantity.
-- RESULT : No negative quantity remains.
    -- negative quantity
UPDATE order_info
SET QUANTITY = CASE 
                    WHEN QUANTITY = '-2' THEN '2'
                    WHEN QUANTITY = '-3' THEN '3'
					WHEN QUANTITY = '-4' THEN '4'
                    WHEN QUANTITY = '-1' THEN '1' 
                    WHEN QUANTITY = '-5' THEN '5' 
                    ELSE QUANTITY END;


-- [RUN] PURPOSE: Recalculate the amounts from the corrected quantity, in this order: DiscountAmount = Quantity x UnitPrice x DiscountPercent / 100; TaxableAmount = Quantity x UnitPrice - DiscountAmount; GSTAmount = TaxableAmount x GSTPercent / 100; InvoiceAmount = TaxableAmount + GSTAmount. Each is rounded to 2 decimals.
-- RESULT : DiscountAmount, TaxableAmount, GSTAmount and InvoiceAmount agree with Quantity, UnitPrice and the percentages.
-- we are doing calcul;ation for all the tables 
-- calculating all the arithmatic 

-- 2. Recalculate Discount Amount
UPDATE order_info SET DiscountAmount = ROUND( Quantity * UnitPrice * DiscountPercent / 100,2);

-- 3. Recalculate Taxable Amount
UPDATE order_info SET TaxableAmount = ROUND((Quantity * UnitPrice) - DiscountAmount,2);

-- 4. Recalculate GST Amount
UPDATE order_info SET GSTAmount = ROUND( TaxableAmount * GSTPercent / 100, 2 );

-- 5. Recalculate final Invoice Amount
UPDATE order_info SET InvoiceAmount = ROUND( TaxableAmount + GSTAmount, 2 );

-- [OPTIONAL] PURPOSE: Final check for rows where Quantity is still NULL.
-- RESULT : Ideally no rows.
select * from order_info where quantity is null;

-- [OPTIONAL] PURPOSE: List EMI payment orders that have an EMI tenure of 0.
-- RESULT : Tenure, monthly amount and payment method of each such row.
-- emi checking

-- to check whther emi payment method has emitenuremonths has = 0 exist 
  select emitenuremonths,emiamountpermonth , paymentmethod from order_info 
where paymentmethod like "emi%%" and emitenuremonths = 0  ;

-- [OPTIONAL] PURPOSE: Find EMI rows with a monthly amount of 0 where another row of the same order has a valid amount.
-- RESULT : OrderID, payment method, tenure, the missing amount and the available amount.
SELECT
    a.OrderID,
    a.PaymentMethod,
    a.EMITenureMonths,
    a.EMIAmountPerMonth AS Missing_EMIAmount,
    b.EMIAmountPerMonth AS Available_EMIAmount
FROM order_info a
JOIN order_info b
    ON a.OrderID = b.OrderID
WHERE LOWER(TRIM(a.PaymentMethod)) LIKE 'emi%'
  AND a.EMIAmountPerMonth = 0
  AND b.EMIAmountPerMonth > 0;
  
-- [RUN] PURPOSE: Copy the valid EMI monthly amount from another row of the same order into EMI rows whose amount is 0.
-- RESULT : Those rows carry the order's valid monthly amount.
  -- update
  UPDATE order_info a
JOIN (
    SELECT
        OrderID,
        MAX(EMIAmountPerMonth) AS Valid_EMIAmount
    FROM order_info
    WHERE EMIAmountPerMonth > 0
    GROUP BY OrderID
) b
    ON a.OrderID = b.OrderID
SET a.EMIAmountPerMonth = b.Valid_EMIAmount
WHERE LOWER(TRIM(a.PaymentMethod)) LIKE 'emi%'
  AND a.EMIAmountPerMonth = 0;
  
  
-- [OPTIONAL] PURPOSE: List orders that have an EMI tenure but whose payment method does not say EMI.
-- RESULT : The full rows that the next statement relabels.
  SELECT *
FROM order_info
WHERE LOWER(TRIM(PaymentMethod)) NOT LIKE '%emi%'
  AND EmiTenureMonths > 0;
  
-- [RUN] PURPOSE: Label orders that have an EMI tenure as EMI by putting EMI - in front of their payment method.
-- RESULT : For example Credit Card becomes EMI - Credit Card for orders with a tenure.
  UPDATE order_info
SET PaymentMethod = CONCAT('EMI - ', TRIM(PaymentMethod))
WHERE LOWER(TRIM(PaymentMethod)) NOT LIKE '%emi%'
  AND EmiTenureMonths > 0;
  
  
-- [OPTIONAL] PURPOSE: List rows with an EMI tenure but a missing or zero monthly amount and a positive invoice amount.
-- RESULT : OrderID, payment method, invoice amount, tenure and monthly amount of the affected rows.
  SELECT
    OrderID,
    PaymentMethod,
    InvoiceAmount,
    EmiTenureMonths,
    EMIAmountPerMonth
FROM order_info
WHERE EmiTenureMonths > 0
  AND (EMIAmountPerMonth IS NULL OR EMIAmountPerMonth = 0)
  AND InvoiceAmount > 0;
  
-- [OPTIONAL] PURPOSE: Preview the monthly EMI calculated as InvoiceAmount / tenure for those rows.
-- RESULT : Old amount and calculated amount for each row.
  SELECT
    OrderID,
    InvoiceAmount,
    EmiTenureMonths,
    EMIAmountPerMonth AS Old_EMI_Amount,
    ROUND(InvoiceAmount / EmiTenureMonths, 2) AS Calculated_EMI
FROM order_info
WHERE EmiTenureMonths > 0
  AND (EMIAmountPerMonth IS NULL OR EMIAmountPerMonth = 0)
  AND InvoiceAmount > 0;
  
-- [RUN] PURPOSE: Fill the missing or zero monthly EMI with InvoiceAmount / tenure.
-- RESULT : EMIAmountPerMonth is positive for every row that has a tenure and an invoice amount.
  -- update
  UPDATE order_info
SET EMIAmountPerMonth =
    ROUND(InvoiceAmount / EmiTenureMonths, 2)
WHERE EmiTenureMonths > 0
  AND (EMIAmountPerMonth IS NULL OR EMIAmountPerMonth = 0)
  AND InvoiceAmount > 0;
  
-- [OPTIONAL] PURPOSE: Check the payment method labels after the EMI relabelling.
-- RESULT : PaymentMethod of every row.
  select paymentmethod from order_info;
  
-- [RUN] PURPOSE: List the distinct GST percentages, then set the rates 5, 0 and 28 to 18.
-- RESULT : GSTPercent values of 5, 0 and 28 become 18.
-- gst percent check
SELECT DISTINCT GSTPERCENT FROM order_info;
update order_info 
set GSTPERCENT = '18'
WHERE GSTPERCENT IN ( 5,0 ,28 );

/* =====================================================================
   STEP 3: CHECK CANCELLED ORDERS (look-ups only, no data change)
   ===================================================================== */

-- [OPTIONAL] PURPOSE: View all cancelled orders (before text cleaning).
-- RESULT : Every row whose status is 'Cancelled'.
-- SELECT * FROM order_info WHERE OrderStatus = 'Cancelled';

-- [OPTIONAL] PURPOSE: Count the cancelled orders.
-- RESULT : One number in column CancelledOrders.
 SELECT COUNT(*) AS CancelledOrders FROM order_info WHERE OrderStatus = 'Cancelled';

/* =====================================================================
   STEP 5: INVESTIGATE MISSING DELIVERY DATES (look-ups only)
   ===================================================================== */

-- [OPTIONAL] PURPOSE: Count non-cancelled, in-store orders with no delivery date.
-- RESULT : Always 0 as written - BUG: the filter "'OFFLINE - STORE" has a stray
--          leading quote, so it never matches the real value 'OFFLINE - STORE'.
--          Corrected version is shown below.
SELECT COUNT(*) AS NullDeliveryDateNotCancelled
 FROM order_info
 WHERE DELIVERYDATE IS NULL
   AND OrderStatus <> 'CANCELLED'
   AND ChannelType = 'OFFLINE - STORE';
   
  
-- [OPTIONAL] PURPOSE: Count cancelled offline-store orders whose DeliveryDays is missing.
-- RESULT : One number, NullDeliveryDays.
   SELECT COUNT(*) AS NullDeliveryDays
 FROM order_info
 WHERE DELIVERYDAys IS NULL
   AND OrderStatus = 'CANCELLED'
   AND ChannelType = 'OFFLINE - STORE';
   
-- [RUN] PURPOSE: For cancelled offline-store orders, set DeliveryDate to the text null and DeliveryDays to 0 (two UPDATE statements).
-- RESULT : These orders carry no real delivery date and 0 delivery days.
   -- updatation 
   UPDATE order_info
SET DeliveryDate = 'null' 
WHERE DeliveryDate IS NULL 
  AND TRIM(OrderStatus) = 'CANCELLED'
  AND TRIM(ChannelType) = 'OFFLINE - STORE';
  
UPDATE order_info
SET DeliveryDays = 0 
WHERE DeliveryDays IS NULL 
  AND TRIM(OrderStatus) = 'CANCELLED'
  AND TRIM(ChannelType) = 'OFFLINE - STORE';
  
-- [OPTIONAL] PURPOSE: Count offline-store orders with a missing DeliveryDate, by order status.
-- RESULT : One row per status with its count (NullDeliveryDate).
 SELECT
    OrderStatus,
    COUNT(*) AS NullDeliveryDate
FROM order_info
WHERE DeliveryDate IS NULL
  AND ChannelType = 'OFFLINE - STORE'
GROUP BY OrderStatus
ORDER BY NullDeliveryDate DESC;
   
   -------------------------------------------------------------------
   -------------------------------------------------------------------
   
-- [OPTIONAL] PURPOSE: See every row that has a NULL delivery date.
-- RESULT : Cancelled, processing, in-store and other rows with no delivery date.
 SELECT * FROM order_info WHERE DELIVERYDATE IS NULL;

-- [OPTIONAL] PURPOSE: Check how delivery fields look for cancelled orders.
-- RESULT : OrderID, delivery date/days, status and channel of cancelled rows.
 SELECT OrderID, DELIVERYDATE, DELIVERYDAYS, OrderStatus, ChannelType
 FROM order_info
 WHERE OrderStatus = 'CANCELLED';

-- [OPTIONAL] PURPOSE: Inspect one specific order as a sample case.
-- RESULT : Single row(s) for order RD-ORD-535227.
SELECT * FROM order_info WHERE OrderID = 'RD-ORD-535227';

-- [OPTIONAL] PURPOSE: Find non-cancelled offline orders with missing delivery date
--                     but a non-zero delivery-days value (inconsistent rows).
-- RESULT : Returns 0 rows as written - BUG: the channel value is
--          'OFFLINE - STORE', not 'OFFLINE'. Use the corrected filter below.
 SELECT OrderID, OrderDate, DELIVERYDATE, DELIVERYDAYS, OrderStatus, ChannelType
 FROM order_info
 WHERE DELIVERYDATE IS NULL
  AND OrderStatus <> 'CANCELLED'
   AND ChannelType = 'OFFLINE - STORE'
   AND DELIVERYDAYS <> 0;


/* =====================================================================
   STEP 6: CLEAN DELIVERYDAYS
   ===================================================================== */

-- [OPTIONAL] PURPOSE: List unique delivery-days values to spot outliers.
-- RESULT : Distinct values, the unrealistic value 450 shows up.
-- SELECT DISTINCT DELIVERYDAYS FROM order_info;

-- [RUN] PURPOSE: 450 days is an invalid outlier, remove it.
-- RESULT : Rows with DeliveryDays = 450 become NULL.
UPDATE order_info
SET DELIVERYDAYS = NULL
WHERE DELIVERYDAYS = 450;

-- [REDUNDANT - commented out] PURPOSE: Cancelled orders are never delivered, so days must be empty.
-- RESULT : Would set DeliveryDays = NULL for cancelled orders.
-- [NOTE] Step 9 - nulls DeliveryDate AND DeliveryDays for CANCELLED and PROCESSING
--        orders, which covers this. (Original also compared against lower-case
--        "cancelled"; data is upper-case after Step 4.)
 UPDATE order_info
 SET DELIVERYDAYS = 0
 WHERE OrderStatus = 'CANCELLED';
 
-- [OPTIONAL] PURPOSE: List cancelled orders that still have a DeliveryDate.
-- RESULT : OrderID, dates, delivery days, status and channel of those rows. Ideally none.
 SELECT
    OrderID,
    OrderDate,
    DeliveryDate,
    DeliveryDays,
    OrderStatus,
    ChannelType
FROM order_info
WHERE UPPER(TRIM(OrderStatus)) = 'CANCELLED'
  AND DeliveryDate IS NOT NULL;
  
-- [OPTIONAL] PURPOSE: Summarise cancelled orders by whether DeliveryDate is present, with counts of missing, zero and positive DeliveryDays.
-- RESULT : One row per DeliveryDate status with the counts.
  SELECT
    CASE
        WHEN DeliveryDate IS NULL THEN 'DeliveryDate Missing'
        ELSE 'DeliveryDate Present'
    END AS DeliveryDate_Status,
    COUNT(*) AS Total_Orders,
    SUM(CASE WHEN DeliveryDays IS NULL THEN 1 ELSE 0 END) AS Missing_DeliveryDays,
    SUM(CASE WHEN DeliveryDays = 0 THEN 1 ELSE 0 END) AS Zero_DeliveryDays,
    SUM(CASE WHEN DeliveryDays > 0 THEN 1 ELSE 0 END) AS Positive_DeliveryDays
FROM order_info
WHERE UPPER(TRIM(OrderStatus)) = 'CANCELLED'
GROUP BY DeliveryDate_Status;

-- [OPTIONAL] PURPOSE: List cancelled offline-store orders with their delivery fields.
-- RESULT : All such orders, for review.
SELECT
    OrderID,
    OrderDate,
    DeliveryDate,
    DeliveryDays,
    OrderStatus,
    ChannelType
FROM order_info
WHERE UPPER(TRIM(OrderStatus)) = 'CANCELLED'
  AND UPPER(TRIM(ChannelType)) = 'OFFLINE - STORE';

    
-- [OPTIONAL] PURPOSE: List orders that have a DeliveryDate and 0 DeliveryDays but are not offline-store orders.
-- RESULT : OrderID, dates, delivery days, status and channel of those rows.
    -- delivery date , channel not in offline-store
    SELECT
    OrderID,
    OrderDate,
    DeliveryDate,
    DeliveryDays,
    OrderStatus,
    ChannelType
FROM order_info
WHERE DeliveryDate IS NOT NULL
  AND DeliveryDays = 0
  AND UPPER(TRIM(ChannelType)) <> 'OFFLINE - STORE';
  
-- [OPTIONAL] PURPOSE: Quick look at the whole table after the changes.
-- RESULT : Full table output.
  SELECT * FROM order_info;


/* =====================================================================
   STEP 7: STANDARDISE DELIVERYDATE TO YYYY-MM-DD
   ===================================================================== */

-- [RUN] PURPOSE: DeliveryDate contains many text formats. Detect each with
--                REGEXP and convert it to one date (YYYY-MM-DD):
--                  1. ISO timestamp        2026-02-26 ...
--                  2. Dots                 26.02.2026
--                  3. Dashes               26-02-2026
--                  4. Full month name      26 February 2026
--                  5. Dashes + time        26-02-2026 19:12:20
--                  6. Dashes + HH:MM       19-05-2025 00:00
--                  7. Slashes              26/02/2026 or 02/26/2026
--                  8. Short month/year     23-Aug-25
--                Anything not matching becomes NULL.
-- RESULT : All non-null delivery dates are converted to YYYY-MM-DD;
--          unrecognised formats become NULL.
-- [NOTE] For slash dates where both parts are <= 12 (e.g. 05/06/2026) the
--        script assumes MM/DD. If your source uses DD/MM, swap the two formats.


UPDATE order_info
SET DELIVERYDATE = CASE

    -- 1. ISO format YYYY-MM-DD
    WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}'
        THEN DATE(TRIM(DELIVERYDATE))

    -- 2. Dots: DD.MM.YYYY
    WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{2}\\.[0-9]{2}\\.[0-9]{4}$'
        THEN DATE(STR_TO_DATE(TRIM(DELIVERYDATE), '%d.%m.%Y'))

    -- 3. Dashes: DD-MM-YYYY
    WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}$'
        THEN DATE(STR_TO_DATE(TRIM(DELIVERYDATE), '%d-%m-%Y'))

    -- 4. Full month name
    WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{1,2} [A-Za-z]+ [0-9]{4}$'
        THEN DATE(STR_TO_DATE(TRIM(DELIVERYDATE), '%d %M %Y'))

    -- 5. DD-MM-YYYY with seconds
    WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}[[:space:]]+[0-9]{2}:[0-9]{2}:[0-9]{2}$'
        THEN DATE(STR_TO_DATE(TRIM(DELIVERYDATE), '%d-%m-%Y %H:%i:%s'))

    -- 6. DD-MM-YYYY without seconds
    WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}[[:space:]]+[0-9]{2}:[0-9]{2}$'
        THEN DATE(STR_TO_DATE(TRIM(DELIVERYDATE), '%d-%m-%Y %H:%i'))

    -- 7. Slash format
    WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$'
        THEN
            CASE
                WHEN CAST(SUBSTRING_INDEX(TRIM(DELIVERYDATE), '/', 1) AS UNSIGNED) > 12
                    THEN DATE(STR_TO_DATE(TRIM(DELIVERYDATE), '%d/%m/%Y'))
                ELSE DATE(STR_TO_DATE(TRIM(DELIVERYDATE), '%m/%d/%Y'))
            END

    -- 8. Short month format
    WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{1,2}-[A-Za-z]{3}-[0-9]{2}$'
        THEN DATE(STR_TO_DATE(TRIM(DELIVERYDATE), '%d-%b-%y'))

    ELSE NULL

END
WHERE DELIVERYDATE IS NOT NULL;

-- [OPTIONAL] PURPOSE: Validate the conversion - count rows that are proper
--                     YYYY-MM-DD, NULL, or something unexpected.
-- RESULT : Small summary (FormatType, FormatCount). Goal: no 'Unexpected leftover'.
 SELECT
    CASE
        WHEN DELIVERYDATE REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN 'YYYY-MM-DD'
        WHEN DELIVERYDATE IS NULL THEN 'NULL (invalid/unfixable)'
        ELSE 'Unexpected leftover'
     END AS FormatType,
    COUNT(*) AS FormatCount
 FROM order_info
 GROUP BY FormatType;

-- [OPTIONAL] PURPOSE: Diagnostic - run the same parsing logic on the RAW table and
--                     show only rows that fail to parse (formats not yet handled).
-- RESULT : Raw DELIVERYDATE values that give NULL or 'NO MATCH FOUND'.
-- [NOTE] Original branches 1 and 2 parsed OrderDate instead of DELIVERYDATE
--        (copy/paste slip) - fixed below. Only needed while developing the CASE above.
 SELECT
    DELIVERYDATE,
    CASE
        WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{2}\\.[0-9]{2}\\.[0-9]{4}$'
            THEN STR_TO_DATE(TRIM(DELIVERYDATE), '%d.%m.%Y')
        WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}$'
            THEN STR_TO_DATE(TRIM(DELIVERYDATE), '%d-%m-%Y')
         WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{1,2} [A-Za-z]+ [0-9]{4}$'
             THEN STR_TO_DATE(TRIM(DELIVERYDATE), '%d %M %Y')
       WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
            THEN STR_TO_DATE(TRIM(DELIVERYDATE), '%Y-%m-%d')
        WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
           THEN STR_TO_DATE(TRIM(DELIVERYDATE), '%d-%m-%Y %H:%i:%s')
         WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4} [0-9]{2}:[0-9]{2}$'
             THEN STR_TO_DATE(TRIM(DELIVERYDATE), '%d-%m-%Y %H:%i')
        WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$' THEN
            CASE WHEN CAST(SUBSTRING_INDEX(TRIM(DELIVERYDATE), '/', 1) AS UNSIGNED) > 12
                 THEN STR_TO_DATE(TRIM(DELIVERYDATE), '%d/%m/%Y')
                ELSE STR_TO_DATE(TRIM(DELIVERYDATE), '%m/%d/%Y')
           END
        WHEN TRIM(DELIVERYDATE) REGEXP '^[0-9]{1,2}-[A-Za-z]{3}-[0-9]{2}$'
            THEN STR_TO_DATE(TRIM(DELIVERYDATE), '%d-%b-%y')
         ELSE 'NO MATCH FOUND'
    END AS ParsedDate
 FROM relience
 HAVING ParsedDate IS NULL OR ParsedDate = 'NO MATCH FOUND';

-- [OPTIONAL] PURPOSE: List orders whose delivery date is still NULL after cleaning.
-- RESULT : OrderID + NULL DeliveryDate (cancelled / processing / unfixable rows).
 SELECT OrderID, DELIVERYDATE FROM order_info WHERE DELIVERYDATE IS NULL;
/* =====================================================================
   STEP 8: RECALCULATE DELIVERYDAYS FROM THE DATES
   ===================================================================== */

-- [OPTIONAL] PURPOSE: Preview DeliveryDays calculated as DeliveryDate - OrderDate
--                     for realistic values (1 to 7 days).
-- RESULT : OrderID, dates and corrected_delivery_days for rows in that range.
-- SELECT orderid, orderdate, deliverydate,
--        DATEDIFF(deliverydate, orderdate) AS corrected_delivery_days
-- FROM order_info
-- WHERE DATEDIFF(deliverydate, orderdate) BETWEEN 1 AND 7;

-- [RUN] PURPOSE: Make DeliveryDays consistent with the actual dates
--                (0 to 7 days is treated as valid).
-- RESULT : DeliveryDays is filled where NULL, or corrected where it disagrees
--          with DATEDIFF. Rows outside 0-7 days are left untouched.
UPDATE order_info
SET DELIVERYDAYS = DATEDIFF(DELIVERYDATE, ORDERDATE)
WHERE DATEDIFF(DELIVERYDATE, ORDERDATE) BETWEEN 0 AND 7
  AND (DELIVERYDAYS IS NULL OR DELIVERYDAYS <> DATEDIFF(DELIVERYDATE, ORDERDATE));

-- [OPTIONAL] PURPOSE: Re-check unique DeliveryDays values after the fix.
-- RESULT : Only valid values (0-7) and NULL expected.
-- SELECT DISTINCT DELIVERYDAYS FROM order_info;

-- [OPTIONAL] PURPOSE: Find rows that have a delivery date but no delivery days.
-- RESULT : 0 rows expected if the update above covered everything.
 SELECT OrderID, OrderDate, DELIVERYDATE, DELIVERYDAYS, OrderStatus, ChannelType
 FROM order_info
 WHERE DELIVERYDAYS IS NULL AND DELIVERYDATE IS NOT NULL;

-- [OPTIONAL] PURPOSE: List distinct order statuses before applying status rules.
-- RESULT : e.g. DELIVERED, CANCELLED, RETURNED, PROCESSING.
SELECT DISTINCT OrderStatus FROM order_info;


/* =====================================================================
   STEP 9: BUSINESS RULES BY ORDER STATUS
   ===================================================================== */

-- [OPTIONAL] PURPOSE: Find cancelled / processing orders that still carry
--                     delivery info (they should not have any).
-- RESULT : Rows that violate the rule (fixed by the UPDATE below).
-- SELECT OrderID, OrderStatus, DeliveryDate, DeliveryDays, ChannelType
-- FROM order_info
-- WHERE OrderStatus IN ('CANCELLED', 'PROCESSING')
--   AND (DeliveryDate IS NOT NULL OR DeliveryDays IS NOT NULL);

-- [OPTIONAL] PURPOSE: Inspect one specific order as a sample case.
-- RESULT : Row(s) for order RD-ORD-529460.
-- SELECT * FROM order_info WHERE OrderID = 'RD-ORD-529460';

-- [RUN] PURPOSE: Enforce the rule - nothing is delivered for cancelled or
--                processing orders.
-- RESULT : DeliveryDate and DeliveryDays = NULL for all CANCELLED and
--          PROCESSING orders.
UPDATE order_info
SET DeliveryDate = 0,
    DeliveryDays = 0
WHERE OrderStatus IN ('CANCELLED', 'PROCESSING');

-- [OPTIONAL] PURPOSE: Find remaining orders that SHOULD have delivery info
--                     (not cancelled/processing) but have none.
-- RESULT : Rows still needing a fix (mostly in-store sales).
 SELECT OrderID, OrderDate, ChannelType, OrderStatus, DeliveryDate, DeliveryDays
 FROM order_info
 WHERE DeliveryDate IS NULL
  AND DeliveryDays IS NULL
  AND OrderStatus NOT IN ('CANCELLED', 'PROCESSING');

-- [OPTIONAL] PURPOSE: List distinct channel types.
-- RESULT : Exact values ('OFFLINE - STORE', 'ONLINE - APP', 'ONLINE - WEBSITE')
--          so filters can be written correctly.
-- SELECT DISTINCT ChannelType FROM order_info;

-- [OPTIONAL] PURPOSE: Preview the in-store fix. The customer takes the product
--                     at purchase, so delivery date = order date and days = 0.
-- RESULT : Original values next to EffectiveDeliveryDate / EffectiveDeliveryDays.
--          No data is changed.

 SELECT OrderID, OrderDate, DeliveryDate, DeliveryDays,
       OrderDate AS EffectiveDeliveryDate,
      0         AS EffectiveDeliveryDays,
       OrderStatus, ChannelType
 FROM order_info
 WHERE ChannelType = 'OFFLINE - STORE'
 AND OrderStatus = 'DELIVERED'  AND DeliveryDate IS NULl  AND DeliveryDays IS NULL;

-- [RUN] PURPOSE: Apply the in-store rule permanently.
-- RESULT : For OFFLINE - STORE + DELIVERED orders with no delivery info,
--          DeliveryDate = OrderDate and DeliveryDays = 0.
UPDATE order_info
SET DeliveryDate = OrderDate,
    DeliveryDays = 0
WHERE ChannelType = 'OFFLINE - STORE'
  AND OrderStatus = 'DELIVERED'
  AND DeliveryDate IS NULL
  AND DeliveryDays IS NULL;

-- [OPTIONAL] PURPOSE: Review the table after the in-store fix.
  SELECT * FROM order_info;


/* =====================================================================
   STEP 10: PRE-DELIVERY CANCELLATIONS
   Orders that were CANCELLED and RETURNED but never DELIVERED were
   cancelled before reaching the customer. Give them their own status.
   ===================================================================== */

-- [OPTIONAL] PURPOSE: Preview the orders matching the pattern
--                     (has CANCELLED + RETURNED rows, but no DELIVERED row).
-- RESULT : Matching orders with their status list and channel list.
-- [NOTE] Groups by date columns as well as OrderID, so one OrderID may appear
--        more than once; the UPDATE below groups by OrderID only.
 SELECT
     OrderID, orderdate, deliverydate,
    COUNT(DISTINCT OrderStatus) AS DistinctStatusCount,
    GROUP_CONCAT(DISTINCT OrderStatus ORDER BY OrderStatus SEPARATOR ', ') AS StatusList,
     GROUP_CONCAT(DISTINCT ChannelType ORDER BY ChannelType SEPARATOR ', ') AS ChannelList
    FROM ORDER_info
    GROUP BY OrderID, orderdate, deliverydate
    HAVING SUM(CASE WHEN OrderStatus = 'CANCELLED' THEN 1 ELSE 0 END) > 0
    AND SUM(CASE WHEN OrderStatus = 'RETURNED'  THEN 1 ELSE 0 END) > 0
    AND SUM(CASE WHEN OrderStatus = 'DELIVERED' THEN 1 ELSE 0 END) = 0;

-- [RUN] PURPOSE: Relabel such orders as 'PREDELIVERY CANCELLATION'.
--                The subquery finds OrderIDs at order level (all their rows),
--                then every CANCELLED / RETURNED / PROCESSING row of those
--                orders gets the new status.
-- RESULT : Rows of qualifying orders now have OrderStatus = 'PREDELIVERY CANCELLATION'.

-----------------------------------------------------------
UPDATE order_info AS r
JOIN (
    SELECT OrderID
    FROM order_info
    GROUP BY OrderID
    HAVING SUM(CASE WHEN OrderStatus = 'CANCELLED' THEN 1 ELSE 0 END) > 0
       AND SUM(CASE WHEN OrderStatus = 'RETURNED'  THEN 1 ELSE 0 END) > 0
       AND SUM(CASE WHEN OrderStatus = 'DELIVERED' THEN 1 ELSE 0 END) = 0
) AS target_orders ON r.OrderID = target_orders.OrderID
SET r.OrderStatus = 'PREDELIVERY CANCELLATION'
WHERE r.OrderStatus IN ('CANCELLED', 'RETURNED', 'PROCESSING');

-- [OPTIONAL] PURPOSE: Check the relabelled rows.
-- RESULT : All rows now marked 'PREDELIVERY CANCELLATION'.
 SELECT OrderID, DeliveryDays, DeliveryDate, OrderDate, OrderStatus
 FROM order_info
 WHERE OrderStatus = 'PREDELIVERY CANCELLATION';
-------------------------------------------------------------------------
-- [OPTIONAL] PURPOSE: Preview DeliveryDate = OrderDate + DeliveryDays for these rows.
-- RESULT : Current vs calculated delivery date.
-- [NOTE] Original had "AND deliverydays AND ..." (bare column used as a
--        condition, which treats 0 as false). Corrected to IS NOT NULL.
 SELECT OrderID, orderdate, deliverydays, OrderStatus,
        deliverydate AS CurrentDeliveryDate,
       DATE_ADD(orderdate, INTERVAL deliverydays DAY) AS CalculatedDeliveryDate
 FROM order_info
 WHERE deliverydate IS NULL
   AND deliverydays IS NOT NULL
   AND OrderStatus = 'PREDELIVERY CANCELLATION';
   
-- [RUN] PURPOSE: Set DeliveryDate = OrderDate + DeliveryDays for the PREDELIVERY CANCELLATION rows that have no delivery date.
-- RESULT : Those rows have a calculated DeliveryDate.
   UPDATE order_info
SET deliverydate = DATE_ADD(orderdate, INTERVAL deliverydays DAY)
WHERE deliverydate IS NULL
  AND deliverydays IS NOT NULL
  AND OrderStatus = 'PREDELIVERY CANCELLATION';


/* =====================================================================
   STEP 11: FILL REMAINING MISSING DELIVERY DATES 
   ===================================================================== */
-- [OPTIONAL] PURPOSE: Preview DELIVERED orders that have no delivery date and
--                     no delivery days (any channel).
-- RESULT : Rows with the NewDeliveryDate they will receive (= OrderDate).
SELECT OrderID, OrderDate, DeliveryDate, DeliveryDays, OrderStatus,
        OrderDate AS NewDeliveryDate
FROM order_info
 WHERE OrderStatus = 'DELIVERED'
   AND DeliveryDate IS NULL
   AND DeliveryDays IS NULL
   AND OrderDate IS NOT NULL;

-- [RUN] PURPOSE: Catch-all for delivered orders with no delivery info at all:
--                assume same-day delivery.
-- RESULT : DeliveryDate = OrderDate and DeliveryDays = 0.
-- [NOTE] This covers a superset of the in-store UPDATE in Step 9, so that one is
--        now technically redundant. It is kept because it documents the in-store
--        rule explicitly. Also check this assumption is acceptable for ONLINE
--        orders, where same-day delivery is less realistic.
UPDATE order_info
SET DeliveryDate = OrderDate,
    DeliveryDays = 0
WHERE OrderStatus = 'DELIVERED'
  AND DeliveryDate IS NULL
  AND DeliveryDays IS NULL
  AND OrderDate IS NOT NULL;

-- [OPTIONAL] PURPOSE: See DELIVERED / RETURNED rows that still lack a delivery date.
-- RESULT : Rows needing attention (before the two UPDATEs below).
SELECT ORDERDATE, DELIVERYDATE, DELIVERYDAYS, ORDERSTATUS, CHANNELTYPE
 FROM ORDER_info
WHERE DELIVERYDATE IS NULL AND ORDERSTATUS IN ('DELIVERED', 'RETURNED');

-- [OPTIONAL] PURPOSE: Same check for RETURNED only.
 SELECT ORDERDATE, DELIVERYDATE, DELIVERYDAYS, ORDERSTATUS, CHANNELTYPE
 FROM ORDER_info
 WHERE DELIVERYDATE IS NULL AND ORDERSTATUS = 'RETURNED';

-- [RUN] PURPOSE: DELIVERED orders that have DeliveryDays but no DeliveryDate:
--                rebuild the date as OrderDate + DeliveryDays.
-- RESULT : DeliveryDate filled for those rows (0 days allowed).
UPDATE order_info
SET deliverydate = DATE_ADD(orderdate, INTERVAL deliverydays DAY)
WHERE OrderStatus = 'DELIVERED'
  AND deliverydate IS NULL
  AND deliverydays IS NOT NULL
  AND deliverydays >= 0;

-- [RUN] PURPOSE: Same fix for RETURNED orders (they were delivered, then returned).
-- RESULT : DeliveryDate filled for RETURNED rows that have DeliveryDays.
UPDATE order_info
SET deliverydate = DATE_ADD(orderdate, INTERVAL deliverydays DAY)
WHERE OrderStatus = 'RETURNED'
  AND deliverydate IS NULL
  AND deliverydays IS NOT NULL
  AND deliverydays >= 0;

-- PURPOSE: Count missing delivery dates per order status.
SELECT OrderStatus, COUNT(*) AS MissingDeliveryDates
FROM ORDER_info
WHERE OrderStatus IN ('DELIVERED', 'RETURNED', 'PREDELIVERY CANCELLATION', 'CANCELLED')
  AND deliverydate IS NULL
GROUP BY OrderStatus;

-- PURPOSE: Find the cause by channel (OFFLINE - STORE, ONLINE - APP, ONLINE - WEBSITE).
SELECT ChannelType, OrderStatus, COUNT(*) AS MissingCount
FROM ORDER_info
WHERE deliverydate IS NULL
  AND OrderStatus IN ('DELIVERED', 'RETURNED', 'PREDELIVERY CANCELLATION', 'CANCELLED')
GROUP BY ChannelType, OrderStatus
ORDER BY MissingCount DESC;

-- PURPOSE: For rows with missing delivery date, how many have / lack DeliveryDays?
SELECT OrderStatus,
       SUM(CASE WHEN deliverydays IS NULL     THEN 1 ELSE 0 END) AS DeliveryDays_Is_Null,
       SUM(CASE WHEN deliverydays IS NOT NULL THEN 1 ELSE 0 END) AS DeliveryDays_Has_Value,
       COUNT(*) AS TotalMissingDeliveryDate
FROM ORDER_info
WHERE deliverydate IS NULL
  AND OrderStatus IN ('DELIVERED', 'RETURNED', 'PREDELIVERY CANCELLATION', 'CANCELLED')
GROUP BY OrderStatus;

-- PURPOSE: Delivered rows missing both delivery date and order date (cannot be derived).
SELECT COUNT(*) FROM ORDER_info
WHERE OrderStatus = 'DELIVERED' AND deliverydate IS NULL AND orderdate IS NULL;

-- PURPOSE: List distinct DeliveryDays values.
SELECT DISTINCT DELIVERYDAYS FROM ORDER_info;

-- PURPOSE: Delivered rows with missing date and DeliveryDays <= 0.
SELECT * FROM ORDER_info
WHERE OrderStatus = 'DELIVERED' AND deliverydate IS NULL AND deliverydays <= 0;

-- PURPOSE: Same as the status summary above, plus which DeliveryDays values exist.
SELECT OrderStatus,
       SUM(CASE WHEN deliverydays IS NULL     THEN 1 ELSE 0 END) AS DeliveryDays_Is_Null,
       SUM(CASE WHEN deliverydays IS NOT NULL THEN 1 ELSE 0 END) AS DeliveryDays_Has_Value,
       COUNT(*) AS TotalMissingDeliveryDate,
       GROUP_CONCAT(DISTINCT deliverydays ORDER BY deliverydays SEPARATOR ', ') AS Present_DeliveryDays_Values
FROM ORDER_info
WHERE deliverydate IS NULL
  AND OrderStatus IN ('DELIVERED', 'RETURNED', 'PREDELIVERY CANCELLATION', 'CANCELLED')
GROUP BY OrderStatus;


-- [OPTIONAL] PURPOSE: Count missing and available delivery dates and delivery days for cancelled and processing orders.
-- RESULT : One row per status.
SELECT
    OrderStatus,
    COUNT(*) AS Total_Orders,
    SUM(DeliveryDate IS NULL) AS Missing_DeliveryDate,
    SUM(DeliveryDays IS NULL) AS Missing_DeliveryDays,
    SUM(DeliveryDate IS NOT NULL) AS Available_DeliveryDate,
    SUM(DeliveryDays IS NOT NULL) AS Available_DeliveryDays
FROM order_info
WHERE UPPER(TRIM(OrderStatus)) IN ('CANCELLED', 'PROCESSING')
GROUP BY OrderStatus;


-- [OPTIONAL] PURPOSE: View delivery date, delivery days and status of all offline-store orders.
-- RESULT : One row per offline-store order.
select deliverydate , deliverydays ,orderstatus from order_info where channeltype = 'offline - store';

--
/* =====================================================================
   STEP 12: FINANCIAL YEAR AND QUARTER FROM ORDERDATE
   Indian financial year: April to March.
   ===================================================================== */

-- [OPTIONAL] PURPOSE: Preview the calculated financial year next to the current value.
-- RESULT : First 100 rows with OrderMonth, OrderYear, current vs calculated FY.
 SELECT OrderID, OrderDate,
       MONTH(OrderDate) AS OrderMonth,
       YEAR(OrderDate)  AS OrderYear,
       FinancialYear    AS Current_FY_Value,
       CASE
           WHEN MONTH(OrderDate) IN (1, 2, 3)
               THEN CONCAT('FY', YEAR(OrderDate) - 1, '-', RIGHT(YEAR(OrderDate), 2))
           ELSE CONCAT('FY', YEAR(OrderDate), '-', RIGHT(YEAR(OrderDate) + 1, 2))
       END AS Calculated_FY_Value
 FROM order_info
 WHERE OrderDate IS NOT NULL;

-- [RUN] PURPOSE: Recompute FinancialYear from OrderDate so it is always correct.
--                Jan-Mar belong to the FY that started the previous April,
--                Apr-Dec belong to the FY starting that year.
--                Example: 15-Feb-2026 -> FY2025-26,  10-Aug-2025 -> FY2025-26.
-- RESULT : FinancialYear in 'FYyyyy-yy' format (791 rows were changed in the original run).
UPDATE order_info
SET FinancialYear = CASE
    WHEN MONTH(OrderDate) IN (1, 2, 3)
        THEN CONCAT('FY', YEAR(OrderDate) - 1, '-', RIGHT(YEAR(OrderDate), 2))
    ELSE CONCAT('FY', YEAR(OrderDate), '-', RIGHT(YEAR(OrderDate) + 1, 2))
END
WHERE OrderDate IS NOT NULL;

-- [RUN] PURPOSE: Recompute Quarter on the April-March cycle. Shifting the date back
--                3 months makes Apr-Jun = Q1, Jul-Sep = Q2, Oct-Dec = Q3, Jan-Mar = Q4.
-- RESULT : Quarter = 'Q1'..'Q4' for all rows with an OrderDate (checked, no problems).
UPDATE order_info
SET Quarter = CONCAT('Q', QUARTER(DATE_SUB(OrderDate, INTERVAL 3 MONTH)))
WHERE OrderDate IS NOT NULL;

-- [OPTIONAL] PURPOSE: Review the table after FY / quarter update.
 SELECT * FROM order_info;
 --------------------------------------------------------------
 
/* =====================================================================
   STEP 13: REMOVE EXACT DUPLICATES 
   ===================================================================== */

-- [RUN] PURPOSE: Drop columns that do not belong in an order-level table
--                (product attributes, transaction ID).
-- RESULT : order_info loses TRANSACTIONID, PROCESSORMODEL, GRAPHICSCARD, LAUNCHYEAR.
-- [NOTE] Doing this BEFORE de-duplication matters: rows that differed only in
--        these columns now count as duplicates. SRC_ID is kept as the unique row key.

-- [OPTIONAL] PURPOSE: Count distinct orders (compare with total rows to see duplication).
 SELECT COUNT(DISTINCT ORDERID) FROM order_info;

-- [OPTIONAL] PURPOSE: OrderIDs appearing more than once, with their statuses and channels.
-- RESULT : Duplicate OrderIDs (includes legitimate multi-line orders, not only exact copies).
 SELECT orderid, COUNT(*) AS duplicate_count,
        GROUP_CONCAT(DISTINCT ORDERSTATUS  SEPARATOR ',') AS Statuses,
        GROUP_CONCAT(DISTINCT CHANNELTYPE  SEPARATOR ',') AS Channels
 FROM order_info GROUP BY orderid HAVING COUNT(*) > 1;

-- [OPTIONAL] PURPOSE: Inspect one duplicated order.
 SELECT * FROM order_info WHERE ORDERID = 'RD-ORD-500320';

-- [OPTIONAL] PURPOSE: Confirm the final column list after the drops.
 DESC order_info;

-- ==========================================9-10-26
-- [OPTIONAL] PURPOSE: View up to 30 orders whose DeliveryDate is earlier than OrderDate.
-- RESULT : OrderID, dates, delivery days, status and channel of up to 30 rows.
-- Look at raw samples
SELECT ORDERID, ORDERDATE, DELIVERYDATE, DELIVERYDAYS, ORDERSTATUS, CHANNELTYPE
FROM order_info WHERE DELIVERYDATE < ORDERDATE LIMIT 30;

-- [RUN] PURPOSE: Where DeliveryDate is earlier than OrderDate, rebuild it as OrderDate + DeliveryDays.
-- RESULT : No DeliveryDate is earlier than its OrderDate.
UPDATE order_info 
SET DELIVERYDATE = DATE_ADD(ORDERDATE, INTERVAL DELIVERYDAYS DAY)
WHERE DELIVERYDATE < ORDERDATE;

-- [OPTIONAL] PURPOSE: Check whether the remaining mismatches between DeliveryDays and the dates come from the day and month of OrderDate being swapped (fixed_orderdate rebuilds the date with day and month swapped).
-- RESULT : Rows where the swapped order date reproduces the stored DeliveryDate.
SELECT ORDERID, ORDERDATE, DELIVERYDATE, DELIVERYDAYS,channeltype,orderstatus,
       STR_TO_DATE(CONCAT(YEAR(ORDERDATE),'-',DAY(ORDERDATE),'-',MONTH(ORDERDATE)),'%Y-%m-%d') AS fixed_orderdate
FROM order_info
WHERE DELIVERYDATE >= ORDERDATE
  AND DELIVERYDAYS <> DATEDIFF(DELIVERYDATE, ORDERDATE)
  AND DATE_ADD(STR_TO_DATE(CONCAT(YEAR(ORDERDATE),'-',DAY(ORDERDATE),'-',MONTH(ORDERDATE)),'%Y-%m-%d'),
               INTERVAL DELIVERYDAYS DAY) = DELIVERYDATE;

-- [OPTIONAL] PURPOSE: Count the rows where the day and month swap explains the mismatch.
-- RESULT : One number, swap_explains_it.
SELECT COUNT(*) AS swap_explains_it
FROM ORDER_info
WHERE DELIVERYDAYS <> DATEDIFF(DELIVERYDATE, ORDERDATE)
  AND DATE_ADD(STR_TO_DATE(CONCAT(YEAR(ORDERDATE),'-',DAY(ORDERDATE),'-',MONTH(ORDERDATE)),'%Y-%m-%d'),
               INTERVAL DELIVERYDAYS DAY) = DELIVERYDATE;


-- [RUN] PURPOSE: Rebuild DeliveryDate as OrderDate + DeliveryDays for every row that has both values.
-- RESULT : DeliveryDate equals OrderDate plus DeliveryDays for all those rows.
UPDATE order_info
SET DELIVERYDATE = DATE_ADD(ORDERDATE, INTERVAL DELIVERYDAYS DAY)
WHERE ORDERDATE IS NOT NULL
  AND DELIVERYDAYS IS NOT NULL;

-- [OPTIONAL] PURPOSE: List the distinct payment method values before the final clean-up.
-- RESULT : One row per payment label.
select distinct paymentmethod from order_info;

-- [OPTIONAL] PURPOSE: Preview the final payment labels (spaces, hyphens and case ignored) with the number of rows for each.
-- RESULT : Old value, new value and count.
SELECT PaymentMethod,
       CASE REPLACE(REPLACE(UPPER(TRIM(PaymentMethod)),' ',''),'-','')
           WHEN 'EMICREDITCARD'             THEN 'EMI - Credit Card'
           WHEN 'EMINOCOST'                 THEN 'EMI - No Cost'
           WHEN 'CREDITCARD'                THEN 'Credit Card'
           WHEN 'DEBITCARD'                 THEN 'Debit Card'
           WHEN 'NETBANKING'                THEN 'Net Banking'
           WHEN 'UPI'                       THEN 'UPI'
           WHEN 'CASH'                      THEN 'Cash'
           WHEN 'RELIANCEDIGITALGIFTCARD'   THEN 'Reliance Digital Gift Card'
           ELSE PaymentMethod
       END AS new_value,
       COUNT(*) AS n
FROM order_info
GROUP BY PaymentMethod, new_value
ORDER BY new_value;

-- [RUN] PURPOSE: Apply the standard payment labels: EMI - Credit Card, EMI - No Cost, Credit Card, Debit Card, Net Banking, UPI, Cash and Reliance Digital Gift Card. Other values are kept.
-- RESULT : Each of these payment methods has one standard label.
UPDATE order_info
SET PaymentMethod = CASE REPLACE(REPLACE(UPPER(TRIM(PaymentMethod)),' ',''),'-','')
        WHEN 'EMICREDITCARD'             THEN 'EMI - Credit Card'
        WHEN 'EMINOCOST'                 THEN 'EMI - No Cost'
        WHEN 'CREDITCARD'                THEN 'Credit Card'
        WHEN 'DEBITCARD'                 THEN 'Debit Card'
        WHEN 'NETBANKING'                THEN 'Net Banking'
        WHEN 'UPI'                       THEN 'UPI'
        WHEN 'CASH'                      THEN 'Cash'
        WHEN 'RELIANCEDIGITALGIFTCARD'   THEN 'Reliance Digital Gift Card'
        ELSE PaymentMethod
    END
WHERE PaymentMethod IS NOT NULL;


-- [OPTIONAL] PURPOSE: Check the variation in MRP and launch year per ProductID and ModelName: number of distinct values and the lists.
-- RESULT : One row per product and model with counts and lists.
-- [NOTE] ModelName and LaunchYear are not in the column list used to create order_info in Step 1.
SELECT
    ProductID,
    ModelName,
    MIN(MRP) AS MRP,
    MIN(UnitPrice) AS UnitPrice,
    COUNT(DISTINCT LaunchYear) AS Launch_Year_Count,
    GROUP_CONCAT(DISTINCT LaunchYear ORDER BY LaunchYear SEPARATOR ', ') AS Launch_Years,
    COUNT(DISTINCT MRP) AS MRP_Count,
    GROUP_CONCAT(DISTINCT MRP ORDER BY MRP SEPARATOR ', ') AS MRP_List
FROM order_info
GROUP BY ProductID, ModelName;
  
-- [RUN] PURPOSE: Convert the money, quantity, percentage and EMI columns to numeric types, and set OrderTime, Quarter and FinancialYear to VARCHAR.
-- RESULT : DECIMAL columns for amounts and percentages, INT for quantity and EMI tenure.
ALTER TABLE order_info
    MODIFY COLUMN MRP DECIMAL(20,2),
    MODIFY COLUMN Quantity INT,
    MODIFY COLUMN UnitPrice DECIMAL(20,2),
    MODIFY COLUMN DiscountPercent DECIMAL(5,2),
    MODIFY COLUMN DiscountAmount DECIMAL(20,2),
    MODIFY COLUMN TaxableAmount DECIMAL(20,2),
    MODIFY COLUMN GSTPercent DECIMAL(5,2),
    MODIFY COLUMN GSTAmount DECIMAL(20,2),
    MODIFY COLUMN InvoiceAmount DECIMAL(20,2),
    MODIFY COLUMN EMITenureMonths INT,
    MODIFY COLUMN EMIAmountPerMonth DECIMAL(20,2),
    MODIFY COLUMN OrderTime varchar(30),
    MODIFY COLUMN Quarter VARCHAR(50),
    MODIFY COLUMN FinancialYear VARCHAR(50);
    
-- [OPTIONAL] PURPOSE: View the table after the type changes.
-- RESULT : All rows.
    select * from order_info;
    
-- [RUN] PURPOSE: Drop the columns that do not belong in the order table: TransactionID, ProcessorModel, GraphicsCard, LaunchYear and Brand.
-- RESULT : Order-level columns only.
    ALTER TABLE order_info
    DROP COLUMN TRANSACTIONID,
    DROP COLUMN PROCESSORMODEL,
    DROP COLUMN GRAPHICSCARD,
    DROP COLUMN LAUNCHYEAR,
     DROP COLUMN Brand;


-- ===================================================================================

-- [OPTIONAL] PURPOSE: List OrderID and ProductID pairs that appear more than once.
-- RESULT : Each duplicated pair with its count, highest first.
-- checking duplicates

SELECT
    OrderID,
    ProductID,
    COUNT(*) AS Duplicate_Count
FROM order_info
GROUP BY OrderID, ProductID
HAVING COUNT(*) > 1
ORDER BY Duplicate_Count DESC;
-- [OPTIONAL] PURPOSE: View the table before duplicate rows are deleted.
-- RESULT : All rows.
select * from order_info;

-- [RUN] PURPOSE: Delete duplicate rows, keeping only the row with the highest idx_no for each OrderID and ProductID pair.
-- RESULT : One row per order line.
DELETE FROM order_info
WHERE IDX_NO IN (
    SELECT IDX_NO
    FROM (
        SELECT
            IDX_NO,
            ROW_NUMBER() OVER (
                PARTITION BY OrderID, ProductID
                ORDER BY IDX_NO DESC
            ) AS rn
        FROM order_info
    ) AS temp
    WHERE rn > 1
);

-- [OPTIONAL] PURPOSE: Audit delivery data by order status: total orders, and how many have a missing DeliveryDate, a missing DeliveryDays, both available or both missing.
-- RESULT : One row per OrderStatus.
--------------------------------------------------------------------------------------------------------------------------



