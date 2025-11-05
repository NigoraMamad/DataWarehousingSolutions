-- 4. refreshing all warehouse data completely. I start by clearing the FactSales table first (because it depends on the dimension tables),
-- then rebuild DimDate, load all dimension tables again, and finally insert data into FactSales. This way everything stays consistent and connected through foreign keys.

-- 1 FK-safe truncate was done by fact table first, then all dims
TRUNCATE TABLE
  dwh.FactSales,
  dwh.DimCustomer,
  dwh.DimProduct,
  dwh.DimEmployee,
  dwh.DimCategory,
  dwh.DimShipper,
  dwh.DimSupplier,
  dwh.DimDate
RESTART IDENTITY;

-- 2 DimDate  that was derived from Orders range
WITH bounds AS (
  SELECT MIN(orderdate)::date AS min_d, MAX(orderdate)::date AS max_d
  FROM stg.staging_orders
),
calendar AS (
  SELECT generate_series(min_d, max_d, interval '1 day')::date AS d
  FROM bounds
)
INSERT INTO dwh.DimDate (DateID, "Date", "Day", "Month", "Year", "Quarter", WeekOfYear)
SELECT
  dwh.to_dateid(d),
  d,
  EXTRACT(DAY FROM d)::smallint,
  EXTRACT(MONTH FROM d)::smallint,
  EXTRACT(YEAR FROM d)::smallint,
  EXTRACT(QUARTER FROM d)::smallint,
  EXTRACT(WEEK FROM d)::smallint
FROM calendar
ORDER BY d;

-- 3 Loading dimension tables from staging (natural keys)
INSERT INTO dwh.DimCustomer
(CustomerID, CompanyName, ContactName, ContactTitle, Address, City, Region, PostalCode, Country, Phone)
SELECT customerid, companyname, contactname, contacttitle, address, city, region, postalcode, country, phone
FROM stg.staging_customers;

INSERT INTO dwh.DimCategory (CategoryID, CategoryName, Description)
SELECT categoryid, categoryname, description
FROM stg.staging_categories;

INSERT INTO dwh.DimSupplier
(SupplierID, CompanyName, ContactName, ContactTitle, Address, City, Region, PostalCode, Country, Phone)
SELECT supplierid, companyname, contactname, contacttitle, address, city, region, postalcode, country, phone
FROM stg.staging_suppliers;

INSERT INTO dwh.DimProduct
(ProductID, ProductName, SupplierID, CategoryID, QuantityPerUnit, UnitPrice, UnitsInStock)
SELECT productid, productname, supplierid, categoryid, quantityperunit, unitprice, unitsinstock
FROM stg.staging_products;

INSERT INTO dwh.DimEmployee
(EmployeeID, LastName, FirstName, Title, BirthDate, HireDate, Address, City, Region, PostalCode, Country, HomePhone, Extension)
SELECT employeeid, lastname, firstname, title, birthdate, hiredate, address, city, region, postalcode, country, homephone, extension
FROM stg.staging_employees;

INSERT INTO dwh.DimShipper (ShipperID, CompanyName, Phone)
SELECT shipperid, companyname, phone
FROM stg.staging_shippers;

-- 4 Loading FactSales (order-line grain; generated columns compute totals)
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
    COALESCE(od.discount,0)::numeric(12,2)
FROM stg.staging_order_details od
JOIN stg.staging_orders    o   ON od.orderid   = o.orderid
JOIN stg.staging_customers c   ON o.customerid = c.customerid
JOIN stg.staging_products  p   ON od.productid = p.productid
LEFT JOIN stg.staging_employees e ON o.employeeid = e.employeeid
LEFT JOIN stg.staging_categories cat ON p.categoryid = cat.categoryid
LEFT JOIN stg.staging_shippers  s   ON o.shipvia  = s.shipperid
LEFT JOIN stg.staging_suppliers sup ON p.supplierid = sup.supplierid
JOIN dwh.DimDate dd ON dd."Date" = o.orderdate::date;


-- 5 Quick validations was done
SELECT 'DimCustomer rows' AS check_name, COUNT(*) FROM dwh.DimCustomer
UNION ALL
SELECT 'DimProduct rows', COUNT(*) FROM dwh.DimProduct
UNION ALL
SELECT 'FactSales rows', COUNT(*) FROM dwh.FactSales;

--output:
"check_name"	"count"
"DimCustomer rows"	20
"DimProduct rows"	22
"FactSales rows"	20
