-- 2. Creating all dimensions and FactSales. Adding FKs and essential indexes. Using generated columns for TotalAmount and TaxAmount. Also providing helper dwh.to_dateid(date).

-- warehouse schema in the same database
CREATE SCHEMA IF NOT EXISTS dwh;

-- safe drop order (fact first)
DROP TABLE IF EXISTS dwh.FactSales CASCADE;
DROP TABLE IF EXISTS dwh.DimDate CASCADE;
DROP TABLE IF EXISTS dwh.DimCustomer CASCADE;
DROP TABLE IF EXISTS dwh.DimProduct CASCADE;
DROP TABLE IF EXISTS dwh.DimEmployee CASCADE;
DROP TABLE IF EXISTS dwh.DimCategory CASCADE;
DROP TABLE IF EXISTS dwh.DimShipper CASCADE;
DROP TABLE IF EXISTS dwh.DimSupplier CASCADE;

-- DimDate with yyyymmdd key
CREATE TABLE dwh.DimDate (
    DateID INTEGER PRIMARY KEY,
    "Date" DATE NOT NULL UNIQUE,
    "Day" SMALLINT NOT NULL,
    "Month" SMALLINT NOT NULL,
    "Year" SMALLINT NOT NULL,
    "Quarter" SMALLINT NOT NULL,
    WeekOfYear SMALLINT NOT NULL
);

-- natural keys per assignment
CREATE TABLE dwh.DimCustomer (
    CustomerID VARCHAR(10) PRIMARY KEY,
    CompanyName TEXT,
    ContactName TEXT,
    ContactTitle TEXT,
    Address TEXT,
    City TEXT,
    Region TEXT,
    PostalCode TEXT,
    Country TEXT,
    Phone TEXT
);

CREATE TABLE dwh.DimCategory (
    CategoryID INTEGER PRIMARY KEY,
    CategoryName TEXT,
    Description TEXT
);

CREATE TABLE dwh.DimSupplier (
    SupplierID INTEGER PRIMARY KEY,
    CompanyName TEXT,
    ContactName TEXT,
    ContactTitle TEXT,
    Address TEXT,
    City TEXT,
    Region TEXT,
    PostalCode TEXT,
    Country TEXT,
    Phone TEXT
);

-- tie product to supplier/category for star joins
CREATE TABLE dwh.DimProduct (
    ProductID INTEGER PRIMARY KEY,
    ProductName TEXT,
    SupplierID INTEGER REFERENCES dwh.DimSupplier(SupplierID),
    CategoryID INTEGER REFERENCES dwh.DimCategory(CategoryID),
    QuantityPerUnit TEXT,
    UnitPrice NUMERIC(12,2),
    UnitsInStock INTEGER
);

CREATE TABLE dwh.DimEmployee (
    EmployeeID INTEGER PRIMARY KEY,
    LastName TEXT,
    FirstName TEXT,
    Title TEXT,
    BirthDate DATE,
    HireDate DATE,
    Address TEXT,
    City TEXT,
    Region TEXT,
    PostalCode TEXT,
    Country TEXT,
    HomePhone TEXT,
    Extension TEXT
);

CREATE TABLE dwh.DimShipper (
    ShipperID INTEGER PRIMARY KEY,
    CompanyName TEXT,
    Phone TEXT
);

-- TaxAmount must not reference another generated column
CREATE TABLE dwh.FactSales (
    SalesID BIGSERIAL PRIMARY KEY,
    DateID INTEGER NOT NULL REFERENCES dwh.DimDate(DateID),
    CustomerID VARCHAR(10) REFERENCES dwh.DimCustomer(CustomerID),
    ProductID INTEGER REFERENCES dwh.DimProduct(ProductID),
    EmployeeID INTEGER REFERENCES dwh.DimEmployee(EmployeeID),
    CategoryID INTEGER REFERENCES dwh.DimCategory(CategoryID),
    ShipperID INTEGER REFERENCES dwh.DimShipper(ShipperID),
    SupplierID INTEGER REFERENCES dwh.DimSupplier(SupplierID),
    QuantitySold INTEGER NOT NULL,
    UnitPrice NUMERIC(12,2) NOT NULL,
    Discount NUMERIC(12,2) DEFAULT 0,
    -- base on raw columns (not on another generated col)
    TotalAmount NUMERIC(14,2) GENERATED ALWAYS AS
        ((QuantitySold * UnitPrice) - COALESCE(Discount,0)) STORED,
    TaxAmount   NUMERIC(14,2) GENERATED ALWAYS AS
        (((QuantitySold * UnitPrice) - COALESCE(Discount,0)) * 0.10) STORED
);


-- only the joins i will actually use
CREATE INDEX ix_factsales_date      ON dwh.FactSales (DateID);
CREATE INDEX ix_factsales_product   ON dwh.FactSales (ProductID);
CREATE INDEX ix_factsales_customer  ON dwh.FactSales (CustomerID);
CREATE INDEX ix_factsales_employee  ON dwh.FactSales (EmployeeID);
CREATE INDEX ix_factsales_category  ON dwh.FactSales (CategoryID);
CREATE INDEX ix_factsales_shipper   ON dwh.FactSales (ShipperID);
CREATE INDEX ix_factsales_supplier  ON dwh.FactSales (SupplierID);

-- helper for Step 2 loads
CREATE OR REPLACE FUNCTION dwh.to_dateid(p_date DATE)
RETURNS INTEGER
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT (EXTRACT(YEAR FROM p_date)::INT * 10000)
       + (EXTRACT(MONTH FROM p_date)::INT * 100)
       +  EXTRACT(DAY  FROM p_date)::INT;
$$;


