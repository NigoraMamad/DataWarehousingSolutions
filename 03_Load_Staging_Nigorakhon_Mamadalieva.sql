-- 3. reloading data from the original Northwind tables into the staging ones.
-- I first clear the staging tables (so the script can be safely rerun anytime), and then copy all data with INSERT…SELECT to keep the same structure as the source.

-- truncate for idempotent reloads
TRUNCATE TABLE
  stg.staging_order_details,
  stg.staging_orders,
  stg.staging_products,
  stg.staging_customers,
  stg.staging_employees,
  stg.staging_categories,
  stg.staging_shippers,
  stg.staging_suppliers
RESTART IDENTITY;

--  raw copy from source => staging (shape already matches)
INSERT INTO stg.staging_customers  SELECT * FROM northwind.customers;
INSERT INTO stg.staging_orders     SELECT * FROM northwind.orders;
INSERT INTO stg.staging_order_details SELECT * FROM northwind.order_details;
INSERT INTO stg.staging_products   SELECT * FROM northwind.products;
INSERT INTO stg.staging_employees  SELECT * FROM northwind.employees;
INSERT INTO stg.staging_categories SELECT * FROM northwind.categories;
INSERT INTO stg.staging_shippers   SELECT * FROM northwind.shippers;
INSERT INTO stg.staging_suppliers  SELECT * FROM northwind.suppliers;


