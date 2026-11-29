-- =====================================================================
-- base_view: everything now comes from ONE table, Order_info
-- =====================================================================
use relience_laptop;

CREATE OR REPLACE VIEW base_view AS
SELECT
    o.OrderID, o.OrderDate, o.OrderTime,
    o.FinancialYear, o.Quarter,
    o.CustomerID, o.ProductID, o.StoreID,
    o.MRP, o.Quantity, o.UnitPrice,
    o.DiscountPercent, o.DiscountAmount,
    o.TaxableAmount, o.GSTPercent, o.GSTAmount, o.InvoiceAmount,
    o.PaymentMethod, o.EMITenureMonths, o.EMIAmountPerMonth,
    o.OrderStatus,
    o.DeliveryDate, o.DeliveryDays, o.ChannelType
FROM Order_info o;


-- =====================================================================
-- reporting_view: base_view + descriptive columns from the 3 dimensions
-- =====================================================================
CREATE OR REPLACE VIEW reporting_view AS
SELECT
    b.OrderID, b.OrderDate, b.OrderTime, b.FinancialYear, b.Quarter,
    -- customer
    b.CustomerID, c.CustomerName, c.Gender, c.Age, c.CustomerSegment,
    -- product
    b.ProductID,
    p.Brand, p.Series, p.ModelName, p.ModelCode, p.ProcessorBrand, p.ProcessorModel,
    p.RAM_GB, p.StorageType, p.StorageCapacity_GB, p.GraphicsCard, p.ScreenSize_inch,
    p.OperatingSystem, p.Color, p.LaunchYear, p.ProductCategory,
    -- money
    b.MRP, b.Quantity, b.UnitPrice, b.DiscountPercent, b.DiscountAmount,
    b.TaxableAmount, b.GSTPercent, b.GSTAmount, b.InvoiceAmount,
    b.PaymentMethod, b.EMITenureMonths, b.EMIAmountPerMonth,
    -- order / delivery
    b.OrderStatus, b.DeliveryDate, b.DeliveryDays, b.ChannelType,
    -- store
    b.StoreID, s.StoreName, s.StoreCity, s.StoreState, s.Region
FROM base_view b
LEFT JOIN Cust_info   c ON c.CustomerID = b.CustomerID
LEFT JOIN Pro_info p ON p.ProductID  = b.ProductID
LEFT JOIN Store_info  s ON s.StoreID    = b.StoreID;


-- ===========================================================================================================================
-- Data quality check on reportingview, split in 5 parts.
-- Run one part at a time: click inside it and press Ctrl+Enter.
-- nulls = NULL values | blanks = empty text | untrimmed = extra spaces
-- bad_num = invalid numbers | distincts = unique values | min_val / max_val = range

-- ===== PART 1: Order identity and dates =====
SELECT 'OrderID' col,SUM(OrderID IS NULL) nulls,SUM(TRIM(OrderID)='') blanks,SUM(OrderID<>TRIM(OrderID)) untrimmed,0 bad_num,COUNT(DISTINCT OrderID) distincts,CAST(MIN(OrderID) AS CHAR) min_val,CAST(MAX(OrderID) AS CHAR) max_val FROM reporting_view
UNION ALL SELECT 'OrderDate',SUM(OrderDate IS NULL),0,0,0,COUNT(DISTINCT OrderDate),CAST(MIN(OrderDate) AS CHAR),CAST(MAX(OrderDate) AS CHAR) FROM reporting_view
UNION ALL SELECT 'OrderTime',SUM(OrderTime IS NULL),0,0,0,COUNT(DISTINCT OrderTime),CAST(MIN(OrderTime) AS CHAR),CAST(MAX(OrderTime) AS CHAR) FROM reporting_view
UNION ALL SELECT 'FinancialYear',SUM(FinancialYear IS NULL),SUM(TRIM(FinancialYear)=''),SUM(FinancialYear<>TRIM(FinancialYear)),0,COUNT(DISTINCT FinancialYear),CAST(MIN(FinancialYear) AS CHAR),CAST(MAX(FinancialYear) AS CHAR) FROM reporting_view
UNION ALL SELECT 'Quarter',SUM(Quarter IS NULL),SUM(TRIM(Quarter)=''),SUM(Quarter<>TRIM(Quarter)),0,COUNT(DISTINCT Quarter),CAST(MIN(Quarter) AS CHAR),CAST(MAX(Quarter) AS CHAR) FROM reporting_view
UNION ALL SELECT 'CustomerID',SUM(CustomerID IS NULL),SUM(TRIM(CustomerID)=''),SUM(CustomerID<>TRIM(CustomerID)),0,COUNT(DISTINCT CustomerID),CAST(MIN(CustomerID) AS CHAR),CAST(MAX(CustomerID) AS CHAR) FROM reporting_view
UNION ALL SELECT 'ProductID',SUM(ProductID IS NULL),SUM(TRIM(ProductID)=''),SUM(ProductID<>TRIM(ProductID)),0,COUNT(DISTINCT ProductID),CAST(MIN(ProductID) AS CHAR),CAST(MAX(ProductID) AS CHAR) FROM reporting_view
UNION ALL SELECT 'StoreID',SUM(StoreID IS NULL),SUM(TRIM(StoreID)=''),SUM(StoreID<>TRIM(StoreID)),0,COUNT(DISTINCT StoreID),CAST(MIN(StoreID) AS CHAR),CAST(MAX(StoreID) AS CHAR) FROM reporting_view;

-- ===== PART 2: Customer =====
SELECT 'CustomerName' col,SUM(CustomerName IS NULL) nulls,SUM(TRIM(CustomerName)='') blanks,SUM(CustomerName<>TRIM(CustomerName)) untrimmed,0 bad_num,COUNT(DISTINCT CustomerName) distincts,CAST(MIN(CustomerName) AS CHAR) min_val,CAST(MAX(CustomerName) AS CHAR) max_val FROM reporting_view
UNION ALL SELECT 'CustomerID',SUM(CustomerID IS NULL),SUM(TRIM(CustomerID)=''),SUM(CustomerID<>TRIM(CustomerID)),0,COUNT(DISTINCT CustomerID),CAST(MIN(CustomerID) AS CHAR),CAST(MAX(CustomerID) AS CHAR) FROM reporting_view
UNION ALL SELECT 'Gender',SUM(Gender IS NULL),SUM(TRIM(Gender)=''),SUM(Gender<>TRIM(Gender)),0,COUNT(DISTINCT Gender),CAST(MIN(Gender) AS CHAR),CAST(MAX(Gender) AS CHAR) FROM reporting_view
UNION ALL SELECT 'Age',SUM(Age IS NULL),0,0,SUM(Age<=0 OR Age>100),COUNT(DISTINCT Age),CAST(MIN(Age) AS CHAR),CAST(MAX(Age) AS CHAR) FROM reporting_view
UNION ALL SELECT 'CustomerSegment',SUM(CustomerSegment IS NULL),SUM(TRIM(CustomerSegment)=''),SUM(CustomerSegment<>TRIM(CustomerSegment)),0,COUNT(DISTINCT CustomerSegment),CAST(MIN(CustomerSegment) AS CHAR),CAST(MAX(CustomerSegment) AS CHAR) FROM reporting_view;

-- ===== PART 3: Product =====
SELECT 'Brand' col,SUM(Brand IS NULL) nulls,SUM(TRIM(Brand)='') blanks,SUM(Brand<>TRIM(Brand)) untrimmed,0 bad_num,COUNT(DISTINCT Brand) distincts,CAST(MIN(Brand) AS CHAR) min_val,CAST(MAX(Brand) AS CHAR) max_val FROM reporting_view
UNION ALL SELECT 'ProductID',SUM(ProductID IS NULL),SUM(TRIM(ProductID)=''),SUM(ProductID<>TRIM(ProductID)),0,COUNT(DISTINCT ProductID),CAST(MIN(ProductID) AS CHAR),CAST(MAX(ProductID) AS CHAR) FROM reporting_view
UNION ALL SELECT 'Series',SUM(Series IS NULL),SUM(TRIM(Series)=''),SUM(Series<>TRIM(Series)),0,COUNT(DISTINCT Series),CAST(MIN(Series) AS CHAR),CAST(MAX(Series) AS CHAR) FROM reporting_view
UNION ALL SELECT 'ModelName',SUM(ModelName IS NULL),SUM(TRIM(ModelName)=''),SUM(ModelName<>TRIM(ModelName)),0,COUNT(DISTINCT ModelName),CAST(MIN(ModelName) AS CHAR),CAST(MAX(ModelName) AS CHAR) FROM reporting_view
UNION ALL SELECT 'ModelCode',SUM(ModelCode IS NULL),SUM(TRIM(ModelCode)=''),SUM(ModelCode<>TRIM(ModelCode)),0,COUNT(DISTINCT ModelCode),CAST(MIN(ModelCode) AS CHAR),CAST(MAX(ModelCode) AS CHAR) FROM reporting_view
UNION ALL SELECT 'ProcessorBrand',SUM(ProcessorBrand IS NULL),SUM(TRIM(ProcessorBrand)=''),SUM(ProcessorBrand<>TRIM(ProcessorBrand)),0,COUNT(DISTINCT ProcessorBrand),CAST(MIN(ProcessorBrand) AS CHAR),CAST(MAX(ProcessorBrand) AS CHAR) FROM reporting_view
UNION ALL SELECT 'ProcessorModel',SUM(ProcessorModel IS NULL),SUM(TRIM(ProcessorModel)=''),SUM(ProcessorModel<>TRIM(ProcessorModel)),0,COUNT(DISTINCT ProcessorModel),CAST(MIN(ProcessorModel) AS CHAR),CAST(MAX(ProcessorModel) AS CHAR) FROM reporting_view
UNION ALL SELECT 'RAM_GB',SUM(RAM_GB IS NULL),0,0,SUM(RAM_GB<=0),COUNT(DISTINCT RAM_GB),CAST(MIN(RAM_GB) AS CHAR),CAST(MAX(RAM_GB) AS CHAR) FROM reporting_view
UNION ALL SELECT 'StorageType',SUM(StorageType IS NULL),SUM(TRIM(StorageType)=''),SUM(StorageType<>TRIM(StorageType)),0,COUNT(DISTINCT StorageType),CAST(MIN(StorageType) AS CHAR),CAST(MAX(StorageType) AS CHAR) FROM reporting_view
UNION ALL SELECT 'StorageCapacity_GB',SUM(StorageCapacity_GB IS NULL),0,0,SUM(StorageCapacity_GB<=0),COUNT(DISTINCT StorageCapacity_GB),CAST(MIN(StorageCapacity_GB) AS CHAR),CAST(MAX(StorageCapacity_GB) AS CHAR) FROM reporting_view
UNION ALL SELECT 'GraphicsCard',SUM(GraphicsCard IS NULL),SUM(TRIM(GraphicsCard)=''),SUM(GraphicsCard<>TRIM(GraphicsCard)),0,COUNT(DISTINCT GraphicsCard),CAST(MIN(GraphicsCard) AS CHAR),CAST(MAX(GraphicsCard) AS CHAR) FROM reporting_view
UNION ALL SELECT 'ScreenSize_inch',SUM(ScreenSize_inch IS NULL),0,0,SUM(ScreenSize_inch<=0),COUNT(DISTINCT ScreenSize_inch),CAST(MIN(ScreenSize_inch) AS CHAR),CAST(MAX(ScreenSize_inch) AS CHAR) FROM reporting_view
UNION ALL SELECT 'OperatingSystem',SUM(OperatingSystem IS NULL),SUM(TRIM(OperatingSystem)=''),SUM(OperatingSystem<>TRIM(OperatingSystem)),0,COUNT(DISTINCT OperatingSystem),CAST(MIN(OperatingSystem) AS CHAR),CAST(MAX(OperatingSystem) AS CHAR) FROM reporting_view
UNION ALL SELECT 'Color',SUM(Color IS NULL),SUM(TRIM(Color)=''),SUM(Color<>TRIM(Color)),0,COUNT(DISTINCT Color),CAST(MIN(Color) AS CHAR),CAST(MAX(Color) AS CHAR) FROM reporting_view
UNION ALL SELECT 'LaunchYear',SUM(LaunchYear IS NULL),0,0,SUM(LaunchYear<=0),COUNT(DISTINCT LaunchYear),CAST(MIN(LaunchYear) AS CHAR),CAST(MAX(LaunchYear) AS CHAR) FROM reporting_view
UNION ALL SELECT 'ProductCategory',SUM(ProductCategory IS NULL),SUM(TRIM(ProductCategory)=''),SUM(ProductCategory<>TRIM(ProductCategory)),0,COUNT(DISTINCT ProductCategory),CAST(MIN(ProductCategory) AS CHAR),CAST(MAX(ProductCategory) AS CHAR) FROM reporting_view;


-- ===== PART 4: Pricing, tax, payment and EMI =====
SELECT 'MRP' col,SUM(MRP IS NULL) nulls,0 blanks,0 untrimmed,SUM(MRP<=0) bad_num,COUNT(DISTINCT MRP) distincts,CAST(MIN(MRP) AS CHAR) min_val,CAST(MAX(MRP) AS CHAR) max_val FROM reporting_view
UNION ALL SELECT 'Quantity',SUM(Quantity IS NULL),0,0,SUM(Quantity<0),COUNT(DISTINCT Quantity),CAST(MIN(Quantity) AS CHAR),CAST(MAX(Quantity) AS CHAR) FROM reporting_view
UNION ALL SELECT 'UnitPrice',SUM(UnitPrice IS NULL),0,0,SUM(UnitPrice<=0),COUNT(DISTINCT UnitPrice),CAST(MIN(UnitPrice) AS CHAR),CAST(MAX(UnitPrice) AS CHAR) FROM reporting_view
UNION ALL SELECT 'DiscountPercent',SUM(DiscountPercent IS NULL),0,0,SUM(DiscountPercent<0 OR DiscountPercent>100),COUNT(DISTINCT DiscountPercent),CAST(MIN(DiscountPercent) AS CHAR),CAST(MAX(DiscountPercent) AS CHAR) FROM reporting_view
UNION ALL SELECT 'DiscountAmount',SUM(DiscountAmount IS NULL),0,0,SUM(DiscountAmount<0),COUNT(DISTINCT DiscountAmount),CAST(MIN(DiscountAmount) AS CHAR),CAST(MAX(DiscountAmount) AS CHAR) FROM reporting_view
UNION ALL SELECT 'TaxableAmount',SUM(TaxableAmount IS NULL),0,0,SUM(TaxableAmount<=0),COUNT(DISTINCT TaxableAmount),CAST(MIN(TaxableAmount) AS CHAR),CAST(MAX(TaxableAmount) AS CHAR) FROM reporting_view
UNION ALL SELECT 'GSTPercent',SUM(GSTPercent IS NULL),0,0,SUM(GSTPercent<0 OR GSTPercent>100),COUNT(DISTINCT GSTPercent),CAST(MIN(GSTPercent) AS CHAR),CAST(MAX(GSTPercent) AS CHAR) FROM reporting_view
UNION ALL SELECT 'GSTAmount',SUM(GSTAmount IS NULL),0,0,SUM(GSTAmount<0),COUNT(DISTINCT GSTAmount),CAST(MIN(GSTAmount) AS CHAR),CAST(MAX(GSTAmount) AS CHAR) FROM reporting_view
UNION ALL SELECT 'InvoiceAmount',SUM(InvoiceAmount IS NULL),0,0,SUM(InvoiceAmount<=0),COUNT(DISTINCT InvoiceAmount),CAST(MIN(InvoiceAmount) AS CHAR),CAST(MAX(InvoiceAmount) AS CHAR) FROM reporting_view
UNION ALL SELECT 'PaymentMethod',SUM(PaymentMethod IS NULL),SUM(TRIM(PaymentMethod)=''),SUM(PaymentMethod<>TRIM(PaymentMethod)),0,COUNT(DISTINCT PaymentMethod),CAST(MIN(PaymentMethod) AS CHAR),CAST(MAX(PaymentMethod) AS CHAR) FROM reporting_view
UNION ALL SELECT 'EMITenureMonths',SUM(EMITenureMonths IS NULL),0,0,SUM(EMITenureMonths<0),COUNT(DISTINCT EMITenureMonths),CAST(MIN(EMITenureMonths) AS CHAR),CAST(MAX(EMITenureMonths) AS CHAR) FROM reporting_view
UNION ALL SELECT 'EMIAmountPerMonth',SUM(EMIAmountPerMonth IS NULL),0,0,SUM(EMIAmountPerMonth<0),COUNT(DISTINCT EMIAmountPerMonth),CAST(MIN(EMIAmountPerMonth) AS CHAR),CAST(MAX(EMIAmountPerMonth) AS CHAR) FROM reporting_view;

-- ===== PART 5: Order status, delivery and store =====
SELECT 'OrderStatus' col,SUM(OrderStatus IS NULL) nulls,SUM(TRIM(OrderStatus)='') blanks,SUM(OrderStatus<>TRIM(OrderStatus)) untrimmed,0 bad_num,COUNT(DISTINCT OrderStatus) distincts,CAST(MIN(OrderStatus) AS CHAR) min_val,CAST(MAX(OrderStatus) AS CHAR) max_val FROM reporting_view
UNION ALL SELECT 'OrderID' col,SUM(OrderID IS NULL) nulls,SUM(TRIM(OrderID)='') blanks,SUM(OrderID<>TRIM(OrderID)) untrimmed,0 bad_num,COUNT(DISTINCT OrderID) distincts,CAST(MIN(OrderID) AS CHAR) min_val,CAST(MAX(OrderID) AS CHAR) max_val FROM reporting_view
UNION ALL SELECT 'DeliveryDate',SUM(DeliveryDate IS NULL),0,0,0,COUNT(DISTINCT DeliveryDate),CAST(MIN(DeliveryDate) AS CHAR),CAST(MAX(DeliveryDate) AS CHAR) FROM reporting_view
UNION ALL SELECT 'DeliveryDays',SUM(DeliveryDays IS NULL),0,0,SUM(DeliveryDays<0),COUNT(DISTINCT DeliveryDays),CAST(MIN(DeliveryDays) AS CHAR),CAST(MAX(DeliveryDays) AS CHAR) FROM reporting_view
UNION ALL SELECT 'ChannelType',SUM(ChannelType IS NULL),SUM(TRIM(ChannelType)=''),SUM(ChannelType<>TRIM(ChannelType)),0,COUNT(DISTINCT ChannelType),CAST(MIN(ChannelType) AS CHAR),CAST(MAX(ChannelType) AS CHAR) FROM reporting_view
UNION ALL SELECT 'StoreName',SUM(StoreName IS NULL),SUM(TRIM(StoreName)=''),SUM(StoreName<>TRIM(StoreName)),0,COUNT(DISTINCT StoreName),CAST(MIN(StoreName) AS CHAR),CAST(MAX(StoreName) AS CHAR) FROM reporting_view
UNION ALL SELECT 'StoreCity',SUM(StoreCity IS NULL),SUM(TRIM(StoreCity)=''),SUM(StoreCity<>TRIM(StoreCity)),0,COUNT(DISTINCT StoreCity),CAST(MIN(StoreCity) AS CHAR),CAST(MAX(StoreCity) AS CHAR) FROM reporting_view
UNION ALL SELECT 'StoreState',SUM(StoreState IS NULL),SUM(TRIM(StoreState)=''),SUM(StoreState<>TRIM(StoreState)),0,COUNT(DISTINCT StoreState),CAST(MIN(StoreState) AS CHAR),CAST(MAX(StoreState) AS CHAR) FROM reporting_view
UNION ALL SELECT 'Region',SUM(Region IS NULL),SUM(TRIM(Region)=''),SUM(Region<>TRIM(Region)),0,COUNT(DISTINCT Region),CAST(MIN(Region) AS CHAR),CAST(MAX(Region) AS CHAR) FROM reporting_view;

-- ======= PART 6 :
-- ============================================================
-- PART 6: CROSS-COLUMN CHECKS on reporting_view
-- Each row = one rule. violations should be 0.
-- Tolerance of 1 rupee is used for rounding. Change if needed.
-- Run each part by clicking inside it and pressing Ctrl+Enter.
-- ============================================================

SELECT 'UnitPrice > MRP' chk, SUM(UnitPrice > MRP) violations FROM reporting_view
UNION ALL SELECT 'Taxable <> UnitPrice*Qty - DiscountAmount', SUM(ABS(UnitPrice*Quantity - DiscountAmount - TaxableAmount) > 1) FROM reporting_view
UNION ALL SELECT 'GSTAmount <> Taxable*GST%/100', SUM(ABS(TaxableAmount*GSTPercent/100 - GSTAmount) > 1) FROM reporting_view
UNION ALL SELECT 'Invoice <> Taxable + GST', SUM(ABS(TaxableAmount + GSTAmount - InvoiceAmount) > 1) FROM reporting_view
UNION ALL SELECT 'DeliveryDate < OrderDate', SUM(DeliveryDate < OrderDate) FROM reporting_view
UNION ALL SELECT 'DeliveryDays <> DATEDIFF(Delivery, Order)', SUM(DeliveryDays <> DATEDIFF(DeliveryDate, OrderDate)) FROM reporting_view
UNION ALL SELECT 'EMI tenure > 0 but PaymentMethod not EMI', SUM(EMITenureMonths > 0 AND PaymentMethod NOT LIKE '%EMI%') FROM reporting_view
UNION ALL SELECT 'PaymentMethod EMI but tenure = 0', SUM(EMITenureMonths = 0 AND PaymentMethod LIKE '%EMI%') FROM reporting_view
UNION ALL SELECT 'EMI total differs from Invoice by > 20%', SUM(EMITenureMonths > 0 AND ABS(EMIAmountPerMonth*EMITenureMonths - InvoiceAmount) > 0.2*InvoiceAmount) FROM reporting_view;


-- ============================================================================================================
-- 1. Which payment methods carry an EMI tenure?
SELECT PaymentMethod, EMITenureMonths > 0 AS has_emi, COUNT(*) rows_cnt
FROM reporting_view GROUP BY PaymentMethod, has_emi ORDER BY PaymentMethod, has_emi;

-- 2. How big is the EMI total compared with the invoice, per tenure?
SELECT EMITenureMonths, COUNT(*) rows_cnt,
       ROUND(MIN(EMIAmountPerMonth*EMITenureMonths/InvoiceAmount),2) min_ratio,
       ROUND(AVG(EMIAmountPerMonth*EMITenureMonths/InvoiceAmount),2) avg_ratio,
       ROUND(MAX(EMIAmountPerMonth*EMITenureMonths/InvoiceAmount),2) max_ratio
FROM reporting_view WHERE EMITenureMonths > 0 GROUP BY EMITenureMonths ORDER BY EMITenureMonths;

SELECT EMITenureMonths,
       SUM(EMIAmountPerMonth = 0) AS zero_emi,
       SUM(EMIAmountPerMonth > 0 AND EMIAmountPerMonth*EMITenureMonths/InvoiceAmount < 0.95) AS below_invoice,
       SUM(EMIAmountPerMonth*EMITenureMonths/InvoiceAmount > 1.5) AS too_high
FROM reporting_view
WHERE EMITenureMonths > 0
GROUP BY EMITenureMonths ORDER BY EMITenureMonths;

SELECT PaymentMethod, COUNT(*) zero_emi_rows
FROM reporting_view
WHERE EMITenureMonths > 0 AND EMIAmountPerMonth = 0
GROUP BY PaymentMethod;

-- Does the implied tenure (Invoice / EMI amount) explain the odd rows?
SELECT EMITenureMonths, ROUND(InvoiceAmount/EMIAmountPerMonth) implied_tenure, COUNT(*) rows_cnt
FROM reporting_view
WHERE EMITenureMonths > 0 AND EMIAmountPerMonth > 0
  AND (EMIAmountPerMonth*EMITenureMonths/InvoiceAmount < 0.95
       OR EMIAmountPerMonth*EMITenureMonths/InvoiceAmount > 1.5)
GROUP BY 1,2 ORDER BY 1,2;

-- For each payment method, how many rows have a tenure, and how many of those have an amount?
SELECT PaymentMethod,
       SUM(EMITenureMonths = 0) no_tenure,
       SUM(EMITenureMonths > 0) with_tenure,
       SUM(EMITenureMonths > 0 AND EMIAmountPerMonth > 0) with_tenure_and_amount
FROM reporting_view GROUP BY PaymentMethod;
-- ============================================================================================================================================================
SELECT PaymentMethod, SUM(EMITenureMonths > 0) with_tenure
FROM reporting_view WHERE PaymentMethod NOT LIKE 'EMI%' GROUP BY PaymentMethod;

SELECT EMITenureMonths, COUNT(*) rows_cnt FROM Order_info GROUP BY EMITenureMonths ORDER BY rows_cnt DESC LIMIT 25;
SELECT SUM(EMIAmountPerMonth = 'NOT AVAILABLE') amt_not_avail, COUNT(*) total FROM Order_info;


-- 3. The 254 suspicious rows
SELECT PaymentMethod, EMITenureMonths, EMIAmountPerMonth, COUNT(*) rows_cnt
FROM reporting_view
WHERE PaymentMethod LIKE '%EMI%' AND EMITenureMonths = 0
GROUP BY PaymentMethod, EMITenureMonths, EMIAmountPerMonth;
-- =============================================================================================
-- Mapping checks: each ID must map to exactly one name. Expect 0 rows.
SELECT 'StoreID' id_col, StoreID id_val, COUNT(DISTINCT StoreName) names, COUNT(DISTINCT StoreCity) cities FROM reporting_view GROUP BY StoreID HAVING names > 1 OR cities > 1;
SELECT 'ProductID' id_col, ProductID id_val, COUNT(DISTINCT ModelName) names, COUNT(DISTINCT ModelCode) codes FROM reporting_view GROUP BY ProductID HAVING names > 1 OR codes > 1;
SELECT 'CustomerID' id_col, CustomerID id_val, COUNT(DISTINCT CustomerName) names, COUNT(DISTINCT Gender) genders FROM reporting_view GROUP BY CustomerID HAVING names > 1 OR genders > 1;



