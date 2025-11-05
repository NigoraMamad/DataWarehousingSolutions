-- 1. Creating temporary (UNLOGGED) staging tables by copying the structure of the original Northwind tables.
-- I didn’t include indexes here, because these tables are only used for quick data loading and transformation, not for complex queries.
-- This makes the insert process much faster and easier to reload when needed.

-- staging schema in the same database as the source
CREATE SCHEMA IF NOT EXISTS stg;

-- staging schema for raw landed data (transient)
DROP TABLE IF EXISTS stg.staging_order_details CASCADE;
DROP TABLE IF EXISTS stg.staging_orders CASCADE;
DROP TABLE IF EXISTS stg.staging_products CASCADE;
DROP TABLE IF EXISTS stg.staging_customers CASCADE;
DROP TABLE IF EXISTS stg.staging_employees CASCADE;
DROP TABLE IF EXISTS stg.staging_categories CASCADE;
DROP TABLE IF EXISTS stg.staging_shippers CASCADE;
DROP TABLE IF EXISTS stg.staging_suppliers CASCADE;

CREATE UNLOGGED TABLE stg.staging_orders
(LIKE northwind.orders INCLUDING DEFAULTS INCLUDING CONSTRAINTS INCLUDING IDENTITY EXCLUDING INDEXES);

CREATE UNLOGGED TABLE stg.staging_order_details
(LIKE northwind.order_details INCLUDING DEFAULTS INCLUDING CONSTRAINTS INCLUDING IDENTITY EXCLUDING INDEXES);

CREATE UNLOGGED TABLE stg.staging_products
(LIKE northwind.products INCLUDING DEFAULTS INCLUDING CONSTRAINTS INCLUDING IDENTITY EXCLUDING INDEXES);

CREATE UNLOGGED TABLE stg.staging_customers
(LIKE northwind.customers INCLUDING DEFAULTS INCLUDING CONSTRAINTS INCLUDING IDENTITY EXCLUDING INDEXES);

CREATE UNLOGGED TABLE stg.staging_employees
(LIKE northwind.employees INCLUDING DEFAULTS INCLUDING CONSTRAINTS INCLUDING IDENTITY EXCLUDING INDEXES);

CREATE UNLOGGED TABLE stg.staging_categories
(LIKE northwind.categories INCLUDING DEFAULTS INCLUDING CONSTRAINTS INCLUDING IDENTITY EXCLUDING INDEXES);

CREATE UNLOGGED TABLE stg.staging_shippers
(LIKE northwind.shippers INCLUDING DEFAULTS INCLUDING CONSTRAINTS INCLUDING IDENTITY EXCLUDING INDEXES);

CREATE UNLOGGED TABLE stg.staging_suppliers
(LIKE northwind.suppliers INCLUDING DEFAULTS INCLUDING CONSTRAINTS INCLUDING IDENTITY EXCLUDING INDEXES);


