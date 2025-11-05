-- 6. Here is a read-only queries that I use to analyze the data in the warehouse.
-- They show things like sales trends, top products and customers, first-week sales, weekly and monthly summaries, median sales per category and country, and category rankings.


-- 1 Sales trends per product category monthly (Jan–Mar) show avg sales/qty/txns grouped by month & category
WITH m AS (
  SELECT
    d."Year", d."Month",
    cat.CategoryID, cat.CategoryName,
    AVG(f.TotalAmount)        AS avg_sales_amount,
    SUM(f.QuantitySold)       AS qty_sold,
    COUNT(*)                  AS txn_count
  FROM dwh.FactSales f
  JOIN dwh.DimDate d        ON f.DateID = d.DateID
  JOIN dwh.DimProduct p     ON f.ProductID = p.ProductID
  JOIN dwh.DimCategory cat  ON p.CategoryID = cat.CategoryID
  WHERE d."Month" IN (1,2,3)                         -- Jan–Mar
  GROUP BY d."Year", d."Month", cat.CategoryID, cat.CategoryName
)
SELECT * FROM m
ORDER BY "Year", "Month", CategoryName;

-- ouptut: was empty
-- so the quick note: my Northwind has no Jan–Mar orders; so i decided to use first three months present.


WITH months_with_data AS (
  SELECT DISTINCT d."Year", d."Month"
  FROM dwh.FactSales f JOIN dwh.DimDate d ON f.DateID = d.DateID
),
first_three AS (
  SELECT "Year","Month"
  FROM months_with_data
  ORDER BY "Year","Month"
  LIMIT 3
),
m AS (
  SELECT
    d."Year", d."Month",
    cat.CategoryID, cat.CategoryName,
    AVG(f.TotalAmount)  AS avg_sales_amount,
    SUM(f.QuantitySold) AS qty_sold,
    COUNT(*)            AS txn_count
  FROM dwh.FactSales f
  JOIN dwh.DimDate d        ON f.DateID = d.DateID
  JOIN dwh.DimProduct p     ON f.ProductID = p.ProductID
  JOIN dwh.DimCategory cat  ON p.CategoryID = cat.CategoryID
  JOIN first_three t        ON t."Year" = d."Year" AND t."Month" = d."Month"
  GROUP BY d."Year", d."Month", cat.CategoryID, cat.CategoryName
)
SELECT * FROM m ORDER BY "Year","Month",CategoryName;

-- output

"Year"	"Month"	"categoryid"	"categoryname"	"avg_sales_amount"	"qty_sold"	"txn_count"
2012	7	1	"Beverages"	345.4750000000000000	37	2
2012	8	2	"Condiments"	398.3416666666666667	115	6
2012	8	3	"Confections"	1243.7333333333333333	110	3
2012	8	4	"Dairy Products"	652.4750000000000000	50	2
2012	8	6	"Meat/Poultry"	534.9500000000000000	20	2
2012	8	7	"Produce"	498.7500000000000000	40	2
2012	8	8	"Seafood"	934.9500000000000000	70	3


-- 2 Top Products by transactions, total sales, and tax (monthly; top 5) ranks per month; keep those appearing in top 5 by any metric
WITH base AS (
  SELECT
    d."Year", d."Month",
    p.ProductID, p.ProductName,
    cat.CategoryID, cat.CategoryName,
    COUNT(*)              AS txn_count,
    SUM(f.TotalAmount)    AS total_sales,
    SUM(f.TaxAmount)      AS total_tax
  FROM dwh.FactSales f
  JOIN dwh.DimDate d       ON f.DateID = d.DateID
  JOIN dwh.DimProduct p    ON f.ProductID = p.ProductID
  JOIN dwh.DimCategory cat ON p.CategoryID = cat.CategoryID
  GROUP BY d."Year", d."Month", p.ProductID, p.ProductName, cat.CategoryID, cat.CategoryName
),
rnk AS (
  SELECT *,
         RANK() OVER (PARTITION BY "Year","Month" ORDER BY txn_count  DESC) AS r_txn,
         RANK() OVER (PARTITION BY "Year","Month" ORDER BY total_sales DESC) AS r_sales,
         RANK() OVER (PARTITION BY "Year","Month" ORDER BY total_tax   DESC) AS r_tax
  FROM base
)
SELECT "Year","Month", ProductID, ProductName, CategoryName,
       txn_count, total_sales, total_tax,
       r_txn, r_sales, r_tax
FROM rnk
WHERE LEAST(r_txn, r_sales, r_tax) <= 5
ORDER BY "Year","Month", r_sales, ProductName;

--output

"Year"	"Month"	"productid"	"productname"	"categoryname"	"txn_count"	"total_sales"	"total_tax"	"r_txn"	"r_sales"	"r_tax"
2012	7	2	"Chang"	"Beverages"	1	475.00	47.50	1	1	1
2012	7	1	"Chai"	"Beverages"	1	215.95	21.60	1	2	2
2012	8	20	"Sir Rodney's Marmalade"	"Confections"	1	2834.95	283.50	1	1	1
2012	8	18	"Carnarvon Tigers"	"Seafood"	1	2500.00	250.00	1	2	2
2012	8	11	"Queso Cabrales"	"Dairy Products"	1	734.95	73.50	1	3	3
2012	8	14	"Tofu"	"Produce"	1	697.50	69.75	1	4	4
2012	8	4	"Chef Anton's Cajun Seasoning"	"Condiments"	1	660.00	66.00	1	5	5
2012	8	17	"Alice Mutton"	"Meat/Poultry"	1	584.90	58.49	1	6	6
2012	8	12	"Queso Manchego La Pastora"	"Dairy Products"	1	570.00	57.00	1	7	7
2012	8	6	"Grandma's Boysenberry Spread"	"Condiments"	1	499.95	50.00	1	8	8
2012	8	9	"Mishi Kobe Niku"	"Meat/Poultry"	1	485.00	48.50	1	9	9
2012	8	19	"Teatime Chocolate Biscuits"	"Confections"	1	460.00	46.00	1	10	10
2012	8	16	"Pavlova"	"Confections"	1	436.25	43.63	1	11	11
2012	8	8	"Northwoods Cranberry Sauce"	"Condiments"	1	399.95	40.00	1	12	12
2012	8	5	"Chef Anton's Gumbo Mix"	"Condiments"	1	320.25	32.03	1	13	13
2012	8	15	"Genen Shouyu"	"Condiments"	1	309.95	31.00	1	14	14
2012	8	7	"Uncle Bob's Organic Dried Pears"	"Produce"	1	300.00	30.00	1	15	15
2012	8	3	"Aniseed Syrup"	"Condiments"	1	199.95	20.00	1	16	16
2012	8	10	"Ikura"	"Seafood"	1	154.90	15.49	1	17	17
2012	8	13	"Konbu"	"Seafood"	1	149.95	15.00	1	18	18


-- 3 Top Five Customers by transactions and total purchases
WITH cust AS (
  SELECT
    c.CustomerID, c.CompanyName,
    COUNT(*)           AS txn_count,
    SUM(f.TotalAmount) AS total_purchases
  FROM dwh.FactSales f
  JOIN dwh.DimCustomer c ON f.CustomerID = c.CustomerID
  GROUP BY c.CustomerID, c.CompanyName
),
r AS (
  SELECT *,
         RANK() OVER (ORDER BY txn_count DESC)      AS r_txn,
         RANK() OVER (ORDER BY total_purchases DESC) AS r_amt
  FROM cust
)
SELECT CustomerID, CompanyName, txn_count, total_purchases, r_txn, r_amt
FROM r
WHERE r_txn <= 5 OR r_amt <= 5
ORDER BY r_amt, r_txn, CompanyName;

--output

"customerid"	"companyname"	"txn_count"	"total_purchases"	"r_txn"	"r_amt"
"BSBEV"	"B's Beverages"	2	3294.95	1	1
"BOTTM"	"Bottom-Dollar Markets"	2	3084.90	1	2
"BLONP"	"Blondesddsl père et fils"	2	1304.95	1	3
"ANATR"	"Ana Trujillo Emparedados y helados"	2	859.95	1	4
"BOLID"	"Bólido Comidas preparadas"	2	847.45	1	5
"ANTON"	"Antonio Moreno Taquería"	2	820.20	1	6
"BONAP"	"Bon app'"	2	746.20	1	7
"AROUT"	"Around the Horn"	2	699.95	1	8
"ALFKI"	"Alfreds Futterkiste"	2	690.95	1	9
"BERGS"	"Berglunds snabbköp"	2	639.90	1	10


--4 Sales graph for first week (days 1–7) of each month totals per day (amount and items) – suitable for plotting
SELECT
  d."Year", d."Month", d."Day",
  SUM(f.TotalAmount)  AS total_sales,
  SUM(f.QuantitySold) AS items_sold
FROM dwh.FactSales f
JOIN dwh.DimDate d ON f.DateID = d.DateID
WHERE d."Day" BETWEEN 1 AND 7
GROUP BY d."Year", d."Month", d."Day"
ORDER BY d."Year", d."Month", d."Day";

--output

"Year"	"Month"	"Day"	"total_sales"	"items_sold"
2012	7	4	690.95	37
2012	8	1	859.95	50
2012	8	2	820.20	35
2012	8	4	699.95	20
2012	8	5	639.90	10
2012	8	7	1304.95	50


-- 5 Weekly sales by product category with monthly totals (last full year) param_year picks the latest year in DimDate by default
WITH param_year AS (
  SELECT (SELECT MAX("Year") FROM dwh.DimDate) AS y
),
weekly AS (
  SELECT
    d."Year", d.WeekOfYear,
    cat.CategoryID, cat.CategoryName,
    SUM(f.TotalAmount) AS weekly_sales
  FROM dwh.FactSales f
  JOIN dwh.DimDate d       ON f.DateID = d.DateID
  JOIN dwh.DimProduct p    ON f.ProductID = p.ProductID
  JOIN dwh.DimCategory cat ON p.CategoryID = cat.CategoryID
  WHERE d."Year" = (SELECT y FROM param_year)
  GROUP BY d."Year", d.WeekOfYear, cat.CategoryID, cat.CategoryName
),
monthly AS (
  SELECT
    d."Year", d."Month",
    cat.CategoryID, cat.CategoryName,
    SUM(f.TotalAmount) AS monthly_sales
  FROM dwh.FactSales f
  JOIN dwh.DimDate d       ON f.DateID = d.DateID
  JOIN dwh.DimProduct p    ON f.ProductID = p.ProductID
  JOIN dwh.DimCategory cat ON p.CategoryID = cat.CategoryID
  WHERE d."Year" = (SELECT y FROM param_year)
  GROUP BY d."Year", d."Month", cat.CategoryID, cat.CategoryName
)
SELECT *
FROM (
  SELECT 'WEEK'::text AS level, w."Year", NULL::int AS "Month",
         w.WeekOfYear, w.CategoryName, w.weekly_sales AS amount
  FROM weekly w
  UNION ALL
  SELECT 'MONTH'::text AS level, m."Year", m."Month",
         NULL::int AS WeekOfYear, m.CategoryName, m.monthly_sales AS amount
  FROM monthly m
) u
-- MONTH first, then WEEK; then by year, month, week, category
ORDER BY
  CASE u.level WHEN 'MONTH' THEN 0 ELSE 1 END,
  u."Year",
  COALESCE(u."Month", 0),
  COALESCE(u.WeekOfYear, 0),
  u.CategoryName;


  --output


"level"	"Year"	"Month"	"weekofyear"	"categoryname"	"amount"
"MONTH"	2012	7		"Beverages"	690.95
"MONTH"	2012	8		"Condiments"	2390.05
"MONTH"	2012	8		"Confections"	3731.20
"MONTH"	2012	8		"Dairy Products"	1304.95
"MONTH"	2012	8		"Meat/Poultry"	1069.90
"MONTH"	2012	8		"Produce"	997.50
"MONTH"	2012	8		"Seafood"	2804.85
"WEEK"	2012		27	"Beverages"	690.95
"WEEK"	2012		31	"Condiments"	2080.10
"WEEK"	2012		31	"Meat/Poultry"	485.00
"WEEK"	2012		31	"Produce"	300.00
"WEEK"	2012		31	"Seafood"	154.90
"WEEK"	2012		32	"Condiments"	309.95
"WEEK"	2012		32	"Confections"	436.25
"WEEK"	2012		32	"Dairy Products"	1304.95
"WEEK"	2012		32	"Meat/Poultry"	584.90
"WEEK"	2012		32	"Produce"	697.50
"WEEK"	2012		32	"Seafood"	2649.95
"WEEK"	2012		33	"Confections"	3294.95


-- 6 Median monthly sales value by product category and customer country note: use PERCENTILE_CONT on per-line totals aggregated to (year,month,cat,country)
WITH line_items AS (
  SELECT
    d."Year", d."Month",
    cat.CategoryName,
    cust.Country,
    f.SalesID,
    SUM(f.TotalAmount) AS line_total
  FROM dwh.FactSales f
  JOIN dwh.DimDate d        ON f.DateID = d.DateID
  JOIN dwh.DimProduct p     ON f.ProductID = p.ProductID
  JOIN dwh.DimCategory cat  ON p.CategoryID = cat.CategoryID
  JOIN dwh.DimCustomer cust ON f.CustomerID = cust.CustomerID
  GROUP BY d."Year", d."Month", cat.CategoryName, cust.Country, f.SalesID
),
median_monthly AS (
  SELECT
    "Year","Month", CategoryName, Country,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY line_total) AS median_sales_value
  FROM line_items
  GROUP BY "Year","Month", CategoryName, Country
)
SELECT * FROM median_monthly
ORDER BY "Year","Month", CategoryName, Country;

--output

"Year"	"Month"	"categoryname"	"country"	"median_sales_value"
2012	7	"Beverages"	"Germany"	345.475
2012	8	"Condiments"	"France"	309.95
2012	8	"Condiments"	"Mexico"	410.1
2012	8	"Condiments"	"UK"	399.95
2012	8	"Confections"	"France"	436.25
2012	8	"Confections"	"UK"	1647.475
2012	8	"Dairy Products"	"France"	652.475
2012	8	"Meat/Poultry"	"Canada"	584.9
2012	8	"Meat/Poultry"	"Sweden"	485
2012	8	"Produce"	"Spain"	697.5
2012	8	"Produce"	"UK"	300
2012	8	"Seafood"	"Canada"	2500
2012	8	"Seafood"	"Spain"	149.95
2012	8	"Seafood"	"Sweden"	154.9


-- 7 Sales ranking by product categories (best-selling first)
WITH cat_sales AS (
  SELECT
    cat.CategoryID, cat.CategoryName,
    SUM(f.TotalAmount) AS total_sales
  FROM dwh.FactSales f
  JOIN dwh.DimProduct p    ON f.ProductID = p.ProductID
  JOIN dwh.DimCategory cat ON p.CategoryID = cat.CategoryID
  GROUP BY cat.CategoryID, cat.CategoryName
)
SELECT
  RANK() OVER (ORDER BY total_sales DESC) AS sales_rank,
  CategoryName,
  total_sales
FROM cat_sales
ORDER BY sales_rank, CategoryName;

--output

"sales_rank"	"categoryname"	"total_sales"
1	"Confections"	3731.20
2	"Seafood"	2804.85
3	"Condiments"	2390.05
4	"Dairy Products"	1304.95
5	"Meat/Poultry"	1069.90
6	"Produce"	997.50
7	"Beverages"	690.95
