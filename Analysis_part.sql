
-- Business questions: queries (MySQL 8.0+)
-- Run views_table.sql first. Schema: relience_laptop
-- Revenue = InvoiceAmount (includes GST).
-- Sales queries read v_sales (Cancelled and Returned excluded).
-- Q25 reads reporting_view (all statuses). Q15 also reads cust_info,
-- because customer city and state are not in reporting_view.
-- Q21: profit margin is not possible, no cost column exists. Revenue and
--      discount effect are shown instead.
-- Q19 and Q20 are answered together in one brand query.

USE Relience_laptop;
 
-- #####################################################################
-- 1. OVERALL SALES PERFORMANCE
-- #####################################################################

CREATE OR REPLACE VIEW v_sales AS
SELECT * FROM reporting_view
WHERE OrderStatus NOT IN ('Cancelled','Returned');
 
-- Q1. Total revenue, orders, units and average order value
SELECT COUNT(DISTINCT OrderID)    AS total_orders,
       SUM(Quantity)  AS total_units,
       ROUND(SUM(InvoiceAmount),0)   AS total_revenue,
       ROUND(SUM(InvoiceAmount)/COUNT(DISTINCT OrderID),0)  AS avg_order_value
FROM v_sales;
 
 
-- Q2. Revenue by financial year and quarter, with change from previous quarter
SELECT FinancialYear, Quarter, orders, units, revenue,
       ROUND(100*(revenue - LAG(revenue) OVER (ORDER BY FinancialYear, Quarter))
             / LAG(revenue) OVER (ORDER BY FinancialYear, Quarter),1) AS qoq_change_pct
FROM (
    SELECT FinancialYear, Quarter,
           COUNT(DISTINCT OrderID) AS orders,
           SUM(Quantity)  AS units,
           ROUND(SUM(InvoiceAmount),0) AS revenue
    FROM v_sales
    GROUP BY FinancialYear, Quarter) q
ORDER BY FinancialYear, Quarter;
 
 
-- Q3. Revenue by calendar month, ranked (rank 1 = highest, last rank = lowest)
SELECT MONTH(OrderDate)                       AS month_no,
       MONTHNAME(OrderDate)                   AS month_name,
       COUNT(DISTINCT OrderID)                AS orders,
       ROUND(SUM(InvoiceAmount),0)            AS revenue,
       RANK() OVER (ORDER BY SUM(InvoiceAmount) DESC) AS revenue_rank
FROM v_sales
GROUP BY MONTH(OrderDate), MONTHNAME(OrderDate)
ORDER BY revenue_rank;
 
 
-- Q4. Average selling price per financial year
--     list_price = UnitPrice (before discount), net_price = after discount, before GST
SELECT FinancialYear,
       SUM(Quantity)                                   AS units,
       ROUND(SUM(UnitPrice*Quantity)/SUM(Quantity),0)  AS avg_list_price,
       ROUND(SUM(TaxableAmount)/SUM(Quantity),0)       AS avg_net_price
FROM v_sales
GROUP BY FinancialYear
ORDER BY FinancialYear;
 
-- Q5. Online versus offline revenue
--     Check the distinct ChannelType values first:
-- SELECT ChannelType, COUNT(*) FROM v_sales GROUP BY ChannelType;
SELECT CASE WHEN ChannelType LIKE 'OFFLINE%' THEN 'Offline'
            WHEN ChannelType LIKE 'ONLINE%'  THEN 'Online'
            ELSE ChannelType END                         AS channel_group,
       COUNT(DISTINCT OrderID)                           AS orders,
       SUM(Quantity)                                     AS units,
       ROUND(SUM(InvoiceAmount),0)                       AS revenue,
       ROUND(100*SUM(InvoiceAmount)/(SELECT SUM(InvoiceAmount) FROM v_sales),1) AS revenue_pct
FROM v_sales
GROUP BY channel_group
ORDER BY revenue DESC;
 
-- Q5 detail: every channel type
SELECT ChannelType,
       COUNT(DISTINCT OrderID)      AS orders,
       ROUND(SUM(InvoiceAmount),0)  AS revenue
FROM v_sales
GROUP BY ChannelType
ORDER BY revenue DESC;
 
 
-- #####################################################################
-- 2. PRODUCT PERFORMANCE ANALYSIS
-- #####################################################################
 
-- Q6. Brands by revenue and units sold
SELECT Brand,
       SUM(Quantity)                AS units,
       ROUND(SUM(InvoiceAmount),0)  AS revenue,
       ROUND(100*SUM(InvoiceAmount)/(SELECT SUM(InvoiceAmount) FROM v_sales),1) AS revenue_pct
FROM v_sales
GROUP BY Brand
ORDER BY revenue DESC;
 
 
-- Q7. Product categories by revenue contribution
SELECT ProductCategory,
       SUM(Quantity)                AS units,
       ROUND(SUM(InvoiceAmount),0)  AS revenue,
       ROUND(100*SUM(InvoiceAmount)/(SELECT SUM(InvoiceAmount) FROM v_sales),1) AS revenue_pct
FROM v_sales
GROUP BY ProductCategory
ORDER BY revenue DESC;
 
 
-- Q8. Top 10 models by units sold
SELECT Brand, ModelName,
       SUM(Quantity)                AS units,
       ROUND(SUM(InvoiceAmount),0)  AS revenue
FROM v_sales
GROUP BY Brand, ModelName
ORDER BY units DESC
LIMIT 10;
 
 
-- Q9. Models with high revenue per unit but sales volume below the model average
WITH model_sales AS (
    SELECT Brand, ModelName,
           SUM(Quantity)       AS units,
           SUM(InvoiceAmount)  AS revenue
    FROM v_sales
    GROUP BY Brand, ModelName
)
SELECT Brand, ModelName, units,
       ROUND(revenue,0) AS revenue,
       ROUND(revenue/units,0) AS revenue_per_unit
FROM model_sales
WHERE units < (SELECT AVG(units) FROM model_sales)
ORDER BY revenue_per_unit DESC
LIMIT 10;
 
 
-- Q10. RAM capacity: sales and revenue
SELECT RAM_GB,
       COUNT(DISTINCT OrderID)      AS orders,
       SUM(Quantity)                AS units,
       ROUND(SUM(InvoiceAmount),0)  AS revenue,
       ROUND(100*SUM(InvoiceAmount)/(SELECT SUM(InvoiceAmount) FROM v_sales),1) AS revenue_pct
FROM v_sales
GROUP BY RAM_GB
ORDER BY RAM_GB;
 
 
-- Q11a. Processor brands
SELECT ProcessorBrand,
       SUM(Quantity)                AS units,
       ROUND(SUM(InvoiceAmount),0)  AS revenue
FROM v_sales
GROUP BY ProcessorBrand
ORDER BY units DESC;
 
-- Q11b. Top 15 processor models
SELECT ProcessorBrand, ProcessorModel,
       SUM(Quantity)                AS units,
       ROUND(SUM(InvoiceAmount),0)  AS revenue
FROM v_sales
GROUP BY ProcessorBrand, ProcessorModel
ORDER BY units DESC
LIMIT 15;
 
 
-- Q12. Operating systems
SELECT OperatingSystem,
       SUM(Quantity)                AS units,
       ROUND(SUM(InvoiceAmount),0)  AS revenue,
       ROUND(100*SUM(InvoiceAmount)/(SELECT SUM(InvoiceAmount) FROM v_sales),1) AS revenue_pct
FROM v_sales
GROUP BY OperatingSystem
ORDER BY revenue DESC;
 
 
-- Q13. Screen size and purchasing preference
SELECT ScreenSize_inch,
       COUNT(DISTINCT OrderID)      AS orders,
       SUM(Quantity)                AS units,
       ROUND(SUM(InvoiceAmount),0)  AS revenue,
       ROUND(100*SUM(Quantity)/(SELECT SUM(Quantity) FROM v_sales),1) AS unit_share_pct
FROM v_sales
GROUP BY ScreenSize_inch
ORDER BY units DESC;
 
 
-- #####################################################################
-- 3. CUSTOMER ANALYSIS
-- #####################################################################
 
-- Q14. Age groups: orders, units and revenue
SELECT CASE WHEN Age < 25 THEN '<25'
            WHEN Age < 35 THEN '25-34'
            WHEN Age < 45 THEN '35-44'
            WHEN Age < 55 THEN '45-54'
            ELSE '55+' END                                AS age_group,
       COUNT(DISTINCT OrderID)                            AS orders,
       SUM(Quantity)                                      AS units,
       ROUND(SUM(InvoiceAmount),0)                        AS revenue,
       ROUND(100*SUM(InvoiceAmount)/(SELECT SUM(InvoiceAmount) FROM v_sales),1) AS revenue_pct
FROM v_sales
GROUP BY age_group
ORDER BY MIN(Age);
 
 
-- Q15. Customer states and cities by revenue
--      cust_info can hold more than one row per CustomerID, so one row is
--      picked per customer first (lowest idx_no) to avoid repeating orders.
WITH cust_loc AS (
    SELECT CustomerID, City, State
    FROM (SELECT CustomerID, City, State,
                 ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY idx_no) AS rn
          FROM cust_info) x
    WHERE rn = 1
)
SELECT l.State,
       COUNT(DISTINCT v.OrderID)      AS orders,
       ROUND(SUM(v.InvoiceAmount),0)  AS revenue
FROM v_sales v
JOIN cust_loc l ON l.CustomerID = v.CustomerID
GROUP BY l.State
ORDER BY revenue DESC;
 
WITH cust_loc AS (
    SELECT CustomerID, City, State
    FROM (SELECT CustomerID, City, State,
                 ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY idx_no) AS rn
          FROM cust_info) x
    WHERE rn = 1
)
SELECT l.City, l.State,
       COUNT(DISTINCT v.OrderID)      AS orders,
       ROUND(SUM(v.InvoiceAmount),0)  AS revenue
FROM v_sales v
JOIN cust_loc l ON l.CustomerID = v.CustomerID
GROUP BY l.City, l.State
ORDER BY revenue DESC
LIMIT 15;
 
 
-- Q16. Average order value by age group
SELECT CASE WHEN Age < 25 THEN '<25'
            WHEN Age < 35 THEN '25-34'
            WHEN Age < 45 THEN '35-44'
            WHEN Age < 55 THEN '45-54'
            ELSE '55+' END                                AS age_group,
       COUNT(DISTINCT OrderID)                            AS orders,
       ROUND(SUM(InvoiceAmount)/COUNT(DISTINCT OrderID),0) AS avg_order_value
FROM v_sales
GROUP BY age_group
ORDER BY MIN(Age);
 
 
-- Q17a. Repeat customers (more than one order), top 20 by revenue
SELECT CustomerID, CustomerName,
       COUNT(DISTINCT OrderID)      AS orders,
       SUM(Quantity)                AS units,
       ROUND(SUM(InvoiceAmount),0)  AS revenue
FROM v_sales
GROUP BY CustomerID, CustomerName
HAVING orders > 1
ORDER BY revenue DESC
LIMIT 20;
 
-- Q17b. Revenue share of repeat customers versus one-time customers
WITH cust AS (
    SELECT CustomerID,
           COUNT(DISTINCT OrderID) AS orders,
           SUM(InvoiceAmount)      AS revenue
    FROM v_sales
    GROUP BY CustomerID
)
SELECT CASE WHEN orders > 1 THEN 'Repeat (2+ orders)' ELSE 'One-time' END AS customer_type,
       COUNT(*)                      AS customers,
       ROUND(SUM(revenue),0)         AS revenue,
       ROUND(100*SUM(revenue)/(SELECT SUM(revenue) FROM cust),1) AS revenue_pct
FROM cust
GROUP BY customer_type;
 
 
-- Q18. Male versus female buying behaviour
SELECT Gender,
       COUNT(DISTINCT CustomerID)                          AS customers,
       COUNT(DISTINCT OrderID)                             AS orders,
       SUM(Quantity)                                       AS units,
       ROUND(SUM(InvoiceAmount),0)                         AS revenue,
       ROUND(SUM(InvoiceAmount)/COUNT(DISTINCT OrderID),0) AS avg_order_value,
       ROUND(AVG(DiscountPercent),2)                       AS avg_discount_pct
FROM v_sales
GROUP BY Gender;
 
-- Q18 detail: what each gender buys (units by brand)
SELECT Gender, Brand, SUM(Quantity) AS units
FROM v_sales
GROUP BY Gender, Brand
ORDER BY Gender, units DESC;
 
 
-- #####################################################################
-- 4. DISCOUNT AND PRICING ANALYSIS
-- #####################################################################
 
-- Q19 and Q20. Discount by brand and its link with sales volume
--     avg_discount_pct  = simple average of DiscountPercent
--     weighted_disc_pct = total discount / total list value (price x quantity)
SELECT Brand,
       ROUND(AVG(DiscountPercent),2)                                  AS avg_discount_pct,
       ROUND(100*SUM(DiscountAmount)/SUM(UnitPrice*Quantity),2)       AS weighted_disc_pct,
       ROUND(SUM(DiscountAmount),0)                                   AS total_discount,
       SUM(Quantity)                                                  AS units,
       ROUND(SUM(InvoiceAmount),0)                                    AS revenue
FROM v_sales
GROUP BY Brand
ORDER BY avg_discount_pct DESC;
 
 
-- Q20 and Q21. Discount band: effect on volume and revenue
SELECT CASE WHEN DiscountPercent = 0  THEN '0%'
            WHEN DiscountPercent <= 5  THEN '0-5%'
            WHEN DiscountPercent <= 10 THEN '5-10%'
            WHEN DiscountPercent <= 20 THEN '10-20%'
            ELSE '20%+' END                                           AS discount_band,
       COUNT(DISTINCT OrderID)                                        AS orders,
       SUM(Quantity)                                                  AS units,
       ROUND(SUM(Quantity)/COUNT(DISTINCT OrderID),2)                 AS units_per_order,
       ROUND(SUM(InvoiceAmount),0)                                    AS revenue,
       ROUND(SUM(InvoiceAmount)/COUNT(DISTINCT OrderID),0)            AS avg_order_value,
       ROUND(SUM(DiscountAmount),0)                                   AS discount_given,
       ROUND(100*SUM(DiscountAmount)/SUM(UnitPrice*Quantity),2)       AS discount_pct_of_list_value
FROM v_sales
GROUP BY discount_band
ORDER BY MIN(DiscountPercent);
 
 
-- Q22. Top 10 models by gap between MRP and the price actually paid (before GST)
SELECT Brand, ModelName,
       SUM(Quantity)   AS units,
       ROUND(SUM(MRP*Quantity)/SUM(Quantity),0) AS avg_mrp,
       ROUND(SUM(TaxableAmount)/SUM(Quantity),0)   AS avg_selling_price,
       ROUND((SUM(MRP*Quantity) - SUM(TaxableAmount))/SUM(Quantity),0) AS avg_gap,
       ROUND(100*(SUM(MRP*Quantity) - SUM(TaxableAmount))/SUM(MRP*Quantity),1) AS gap_pct
FROM v_sales
GROUP BY Brand, ModelName
ORDER BY avg_gap DESC
LIMIT 10;
 
 
-- #####################################################################
-- 5. STORE AND OPERATIONAL ANALYSIS
-- #####################################################################
 
-- Q23a. Regions
SELECT Region,
       COUNT(DISTINCT OrderID)      AS orders,
       ROUND(SUM(InvoiceAmount),0)  AS revenue
FROM v_sales
GROUP BY Region
ORDER BY revenue DESC;
 
-- Q23b. Store cities (top 15)
SELECT StoreCity, StoreState,
       COUNT(DISTINCT OrderID)      AS orders,
       ROUND(SUM(InvoiceAmount),0)  AS revenue
FROM v_sales
GROUP BY StoreCity, StoreState
ORDER BY revenue DESC
LIMIT 15;
 
-- Q23c. Stores (top 15)
SELECT StoreID, StoreName, StoreCity,
       COUNT(DISTINCT OrderID)      AS orders,
       ROUND(SUM(InvoiceAmount),0)  AS revenue
FROM v_sales
GROUP BY StoreID, StoreName, StoreCity
ORDER BY revenue DESC
LIMIT 15;
 
 
-- Q24a. Average delivery time, delivered orders only
--       avg_days_excl_same_day ignores 0-day orders (in-store, same-day) so that
--       it shows the real transit time of orders that were shipped.
SELECT ROUND(AVG(DeliveryDays),1)             AS avg_days,
       ROUND(AVG(NULLIF(DeliveryDays,0)),1)   AS avg_days_excl_same_day,
       MAX(DeliveryDays)                      AS max_days
FROM v_sales
WHERE OrderStatus = 'Delivered';
 
-- Q24b. Regions ranked by longest delivery time
SELECT Region,
       COUNT(*)                                          AS delivered_orders,
       ROUND(AVG(DeliveryDays),1)                        AS avg_days,
       ROUND(AVG(NULLIF(DeliveryDays,0)),1)              AS avg_days_excl_same_day,
       MAX(DeliveryDays)                                 AS max_days,
       ROUND(100*SUM(DeliveryDays > 7)/COUNT(*),1)       AS pct_over_7_days
FROM v_sales
WHERE OrderStatus = 'Delivered'
GROUP BY Region
ORDER BY avg_days_excl_same_day DESC;
 
 
-- Q25. Share of orders by status (all orders, cancelled and returned included)
--      Cancelled = Cancelled + PREDELIVERY CANCELLATION, Pending = Processing
SELECT CASE WHEN OrderStatus LIKE '%CANCEL%' THEN 'Cancelled'
            WHEN OrderStatus = 'Processing'  THEN 'Pending'
            ELSE OrderStatus END                                      AS status_group,
       COUNT(DISTINCT OrderID)                                        AS orders,
       ROUND(100*COUNT(DISTINCT OrderID)
             /(SELECT COUNT(DISTINCT OrderID) FROM reporting_view),1) AS order_pct
FROM reporting_view
GROUP BY status_group
ORDER BY orders DESC;
 

-----------------------------------------------------------------------------------------------------------




















