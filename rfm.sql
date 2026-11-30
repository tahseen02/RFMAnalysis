-- Step 1: Append all monthly tables into 1 table- sales_2025
CREATE OR REPLACE TABLE `rfmanalysis2025.sales.sales_2025` 
AS 
SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202501` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202502` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202503` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202504` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202505` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202506` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202507` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202508` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202509` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202510` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202511` 
  UNION ALL SELECT orderID, CustomerID, OrderDate, ProductType, OrderValue FROM `rfmanalysis2025.sales.sales202512`; 

-- Step 2: Calculate Recency, Frequency, M  onetary 
CREATE OR REPLACE VIEW `rfmanalysis2025.sales.rfmmetrics` 
AS 
WITH analysis_date AS (
  SELECT DATE('2025-12-31') AS end_date 
), 
rfm AS (
  SELECT CustomerId, 
  MAX(OrderDate) AS last_purchase_date, 
  DATE_DIFF((SELECT end_date FROM analysis_date), MAX(OrderDate), DAY) AS recency, 
  COUNT(*) AS frequency, 
  SUM(OrderValue) AS monetary 
  FROM `rfmanalysis2025.sales.sales_2025` 
  GROUP BY CustomerId
) 
SELECT 
*
FROM rfm; 

-- Step 3: Assign deciles (5 = best, 1 = worst) 
CREATE OR REPLACE VIEW `rfmanalysis2025.sales.rfm_scores` 
AS 
SELECT *, 
  NTILE(5) OVER(ORDER BY recency DESC) AS r_score, 
  NTILE(5) OVER(ORDER BY frequency ASC) AS f_score, 
  NTILE(5) OVER(ORDER BY monetary ASC) AS m_score
FROM `rfmanalysis2025.sales.rfmmetrics`; 

-- Step 4: Create Power BI ready Table - 1 
CREATE OR REPLACE TABLE `rfmanalysis2025.sales.customer_base`
AS
  SELECT CustomerId,
  last_purchase_date, 
  recency,
  frequency,
  monetary,
  r_score,
  f_score,
  m_score,
  CASE
    WHEN r_score >= 4 AND f_score >= 4 THEN 'Champions'
    WHEN r_score = 3 AND f_score >= 4 THEN 'Loyal Customers'
    WHEN r_score >= 4 AND f_score = 1 THEN 'New High-Potential Customers'
    WHEN r_score IN (2, 3, 4) AND f_score = 2 THEN 'Promising Customers'
    WHEN r_score = 3 AND f_score = 3 THEN 'Needs Attention'
    WHEN r_score <= 2 AND f_score >= 3 THEN 'Customers At Risk'
    WHEN r_score = 1 AND f_score <= 2 THEN 'Lost Customers'
    ELSE 'Potential Customers'
  END AS segments, 
   CASE
    WHEN m_score >= 4 THEN 'Premium Customers'
    WHEN m_score = 3 THEN 'Core Customers'
    ELSE 'Budget Customers'
  END AS value_segment
  FROM `rfmanalysis2025.sales.rfm_scores`; 

-- Step 5: Create Power BI ready Table - 2 
CREATE OR REPLACE TABLE `rfmanalysis2025.sales.segment_summary`
AS
SELECT
  segments,
  value_segment,  
  COUNT(*) AS customer_count,
  ROUND(SUM(monetary), 2) AS total_revenue,
  ROUND(AVG(monetary), 2) AS average_revenue
FROM `rfmanalysis2025.sales.customer_base`
GROUP BY segments, value_segment
ORDER BY CASE
    WHEN segments= 'Champions' THEN 1
    WHEN segments= 'Loyal Customers' THEN 2
    WHEN segments= 'New High-Potential Customers' THEN 3
    WHEN segments= 'Promising Customers' THEN 4
    WHEN segments= 'Needs Attention' THEN 5
    WHEN segments= 'Customers At Risk' THEN 6
    WHEN segments= 'Lost Customers' THEN 7
    ELSE 8
  END, 
  CASE 
    WHEN value_segment = 'Premium Customers' THEN 1 
    WHEN value_segment = 'Core Customers' THEN 2
    ELSE 3 
  END; 




