-- 5. In this part, I load the FactSales table with all the combined data from the staging and dimension tables.
-- I first clear the old data so the script can be run again safely, then insert new rows at the order-line level. The TotalAmount and TaxAmount are calculated automatically because they are generated columns.
-- At the end, I run a few quick validation queries to check that the counts match and that there are no missing keys or negative totals.


TRUNCATE dwh.FactSales RESTART IDENTITY;

--  order-line grain; generated columns will compute automatically
INSERT INTO dwh.FactSales
(DateID, CustomerID, ProductID, EmployeeID, CategoryID, ShipperID, SupplierID,
 QuantitySold, UnitPrice, Discount)
SELECT
    dd.DateID,
    c.customerid,
    p.productid,
    e.employeeid,
    cat.categoryid,
    s.shipperid,
    sup.supplierid,
    od.quantity::int,
    od.unitprice::numeric(12,2),
    COALESCE(od.discount, 0)::numeric(12,2)   --  spec treats discount as absolute
FROM stg.staging_order_details od
JOIN stg.staging_orders    o   ON od.orderid   = o.orderid
JOIN stg.staging_customers c   ON o.customerid = c.customerid
JOIN stg.staging_products  p   ON od.productid = p.productid
LEFT JOIN stg.staging_employees e ON o.employeeid = e.employeeid
LEFT JOIN stg.staging_categories cat ON p.categoryid = cat.categoryid
LEFT JOIN stg.staging_shippers  s   ON o.shipvia  = s.shipperid
LEFT JOIN stg.staging_suppliers sup ON p.supplierid = sup.supplierid
JOIN dwh.DimDate dd ON dd."Date" = o.orderdate::date;


-- validation step: 

-- counts (dim vs staging should align 1:1)
SELECT 'DimCustomer vs staging_customers' AS check_name,
       (SELECT COUNT(*) FROM dwh.DimCustomer) AS dim_cnt,
       (SELECT COUNT(*) FROM stg.staging_customers) AS stg_cnt;

-- output 
"check_name"	"dim_cnt"	"stg_cnt"
"DimCustomer vs staging_customers"	20	20

SELECT 'DimProduct vs staging_products' AS check_name,
       (SELECT COUNT(*) FROM dwh.DimProduct),
       (SELECT COUNT(*) FROM stg.staging_products);

--output:
"check_name"	"count"	"count-2"
"DimProduct vs staging_products"	22	22

-- fact rowcount should equal order_details rows
SELECT 'FactSales vs staging_order_details' AS check_name,
       (SELECT COUNT(*) FROM dwh.FactSales),
       (SELECT COUNT(*) FROM stg.staging_order_details);

--output

"check_name"	"count"	"count-2"
"FactSales vs staging_order_details"	20	20

-- FK sanity (should be zero)
SELECT 'Missing DateID' AS check_name, COUNT(*) AS cnt
FROM dwh.FactSales f LEFT JOIN dwh.DimDate d ON f.DateID = d.DateID
WHERE d.DateID IS NULL;

--output

"check_name"	"cnt"
"Missing DateID"	0

SELECT 'Negative totals (should be 0)' AS check_name, COUNT(*) AS cnt
FROM dwh.FactSales WHERE TotalAmount < 0;

--output

"check_name"	"cnt"
"Negative totals (should be 0)"	0
