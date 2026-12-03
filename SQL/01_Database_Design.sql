
-- ============================================================
-- PROJECT: BUSINESS PERFORMANCE DIAGNOSIS &
--          PROFITABILITY ANALYTICS
-- PHASE 2: SQL SERVER BUSINESS INTELLIGENCE
-- FILE: 01_Database_Design.sql
-- STEP 1: DATABASE CREATION
-- ============================================================

USE master;
GO

-- Create the project database only if it does not exist

IF DB_ID(N'Business_Performance_Analytics') IS NULL
BEGIN
    CREATE DATABASE Business_Performance_Analytics;
END;
GO

-- Set the database context

USE Business_Performance_Analytics;
GO

-- Validate database creation

SELECT
    DB_NAME() AS Database_Name,
    name AS Database_Status,
    state_desc AS Database_State,
    compatibility_level AS Compatibility_Level
FROM sys.databases
WHERE name = N'Business_Performance_Analytics';
GO



-- ============================================================
-- STEP 2: CREATE DATABASE SCHEMAS
-- ============================================================

USE Business_Performance_Analytics;
GO

-- 1. Raw data schema
IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'raw'
)
BEGIN
    EXEC('CREATE SCHEMA raw');
END;
GO

-- 2. Analytics schema
IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'analytics'
)
BEGIN
    EXEC('CREATE SCHEMA analytics');
END;
GO

-- 3. Reporting schema
IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'reporting'
)
BEGIN
    EXEC('CREATE SCHEMA reporting');
END;
GO

-- ============================================================
-- SCHEMA VALIDATION
-- ============================================================

SELECT
    name AS Schema_Name,
    schema_id AS Schema_ID
FROM sys.schemas
WHERE name IN ('raw', 'analytics', 'reporting')
ORDER BY name;
GO



-- ============================================================
-- STEP 3: CREATE DIMENSION TABLES
-- ============================================================

USE Business_Performance_Analytics;
GO

-- 1. CUSTOMER DIMENSION

IF OBJECT_ID('raw.dim_customers', 'U') IS NULL
BEGIN
    CREATE TABLE raw.dim_customers (
        Customer_ID VARCHAR(30) NOT NULL,
        Customer_Name NVARCHAR(200) NULL,
        Segment NVARCHAR(100) NULL,
        Industry NVARCHAR(100) NULL,
        Region_ID VARCHAR(30) NULL,
        Signup_Date DATE NULL,

        CONSTRAINT PK_dim_customers
            PRIMARY KEY (Customer_ID)
    );
END;
GO

-- 2. DATE DIMENSION

IF OBJECT_ID('raw.dim_date', 'U') IS NULL
BEGIN
    CREATE TABLE raw.dim_date (
        [Date] DATE NOT NULL,
        Date_ID INT NOT NULL,
        [Year] INT NULL,
        [Quarter] VARCHAR(10) NULL,
        Month_No INT NULL,
        Month_Name VARCHAR(20) NULL,
        Year_Month VARCHAR(10) NULL,
        [Weekday] VARCHAR(20) NULL,
        Is_Weekend BIT NULL,

        CONSTRAINT PK_dim_date
            PRIMARY KEY (Date_ID),

        CONSTRAINT UQ_dim_date_Date
            UNIQUE ([Date])
    );
END;
GO

-- 3. PRODUCT DIMENSION

IF OBJECT_ID('raw.dim_products', 'U') IS NULL
BEGIN
    CREATE TABLE raw.dim_products (
        Product_ID VARCHAR(30) NOT NULL,
        Category NVARCHAR(100) NULL,
        Subcategory NVARCHAR(100) NULL,
        Brand NVARCHAR(100) NULL,
        Product_Name NVARCHAR(250) NULL,
        List_Price DECIMAL(18, 4) NULL,
        Unit_Cost DECIMAL(18, 4) NULL,

        CONSTRAINT PK_dim_products
            PRIMARY KEY (Product_ID)
    );
END;
GO

-- 4. REGION DIMENSION

IF OBJECT_ID('raw.dim_regions', 'U') IS NULL
BEGIN
    CREATE TABLE raw.dim_regions (
        Region_ID VARCHAR(30) NOT NULL,
        Region NVARCHAR(100) NULL,
        [State] NVARCHAR(100) NULL,
        City NVARCHAR(100) NULL,

        CONSTRAINT PK_dim_regions
            PRIMARY KEY (Region_ID)
    );
END;
GO

-- 5. SALESPERSON DIMENSION

IF OBJECT_ID('raw.dim_salespersons', 'U') IS NULL
BEGIN
    CREATE TABLE raw.dim_salespersons (
        Salesperson_ID VARCHAR(30) NOT NULL,
        Salesperson_Name NVARCHAR(200) NULL,
        Region_ID VARCHAR(30) NULL,
        Experience_Years INT NULL,
        Team NVARCHAR(100) NULL,

        CONSTRAINT PK_dim_salespersons
            PRIMARY KEY (Salesperson_ID)
    );
END;
GO

-- ============================================================
-- DIMENSION TABLE VALIDATION
-- ============================================================

SELECT
    s.name AS Schema_Name,
    t.name AS Table_Name,
    COUNT(c.column_id) AS Column_Count
FROM sys.tables t
INNER JOIN sys.schemas s
    ON t.schema_id = s.schema_id
INNER JOIN sys.columns c
    ON t.object_id = c.object_id
WHERE s.name = 'raw'
  AND t.name IN (
      'dim_customers',
      'dim_date',
      'dim_products',
      'dim_regions',
      'dim_salespersons'
  )
GROUP BY
    s.name,
    t.name
ORDER BY
    t.name;
GO



-- STEP 3: DIAGNOSE MISSING DIMENSION TABLES

USE Business_Performance_Analytics;
GO

-- 1. Confirm the current database
SELECT DB_NAME() AS Current_Database;
GO

-- 2. Check whether the raw schema exists
SELECT
    name AS Schema_Name
FROM sys.schemas
WHERE name = 'raw';
GO

-- 3. List all existing user tables
SELECT
    s.name AS Schema_Name,
    t.name AS Table_Name
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
ORDER BY
    s.name,
    t.name;
GO


USE Business_Performance_Analytics;
GO

SELECT
    s.name AS Schema_Name,
    t.name AS Table_Name,
    COUNT(c.column_id) AS Column_Count
FROM sys.tables AS t
JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
JOIN sys.columns AS c
    ON t.object_id = c.object_id
WHERE s.name = 'raw'
GROUP BY
    s.name,
    t.name
ORDER BY
    t.name;
GO



USE Business_Performance_Analytics;
GO

-- Create customer dimension table
CREATE TABLE raw.dim_customers (
    Customer_ID VARCHAR(30) NOT NULL,
    Customer_Name NVARCHAR(200) NULL,
    Segment NVARCHAR(100) NULL,
    Industry NVARCHAR(100) NULL,
    Region_ID VARCHAR(30) NULL,
    Signup_Date DATE NULL,

    CONSTRAINT PK_dim_customers
        PRIMARY KEY (Customer_ID)
);
GO

-- Verify table creation
SELECT
    SCHEMA_NAME(schema_id) AS Schema_Name,
    name AS Table_Name
FROM sys.tables
WHERE name = 'dim_customers';
GO

-- Verify columns
SELECT
    COLUMN_NAME,
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'raw'
  AND TABLE_NAME = 'dim_customers'
ORDER BY ORDINAL_POSITION;
GO


USE Business_Performance_Analytics;
GO

-- ============================================================
-- 1. DATE DIMENSION
-- ============================================================

IF OBJECT_ID('raw.dim_date', 'U') IS NULL
BEGIN
    CREATE TABLE raw.dim_date (
        [Date] DATE NOT NULL,
        Date_ID INT NOT NULL,
        [Year] INT NULL,
        [Quarter] VARCHAR(10) NULL,
        Month_No INT NULL,
        Month_Name VARCHAR(20) NULL,
        Year_Month VARCHAR(10) NULL,
        [Weekday] VARCHAR(20) NULL,
        Is_Weekend BIT NULL,

        CONSTRAINT PK_dim_date
            PRIMARY KEY (Date_ID),

        CONSTRAINT UQ_dim_date_Date
            UNIQUE ([Date])
    );
END;
GO

-- ============================================================
-- 2. PRODUCT DIMENSION
-- ============================================================

IF OBJECT_ID('raw.dim_products', 'U') IS NULL
BEGIN
    CREATE TABLE raw.dim_products (
        Product_ID VARCHAR(30) NOT NULL,
        Category NVARCHAR(100) NULL,
        Subcategory NVARCHAR(100) NULL,
        Brand NVARCHAR(100) NULL,
        Product_Name NVARCHAR(250) NULL,
        List_Price DECIMAL(18,4) NULL,
        Unit_Cost DECIMAL(18,4) NULL,

        CONSTRAINT PK_dim_products
            PRIMARY KEY (Product_ID)
    );
END;
GO

-- ============================================================
-- 3. REGION DIMENSION
-- ============================================================

IF OBJECT_ID('raw.dim_regions', 'U') IS NULL
BEGIN
    CREATE TABLE raw.dim_regions (
        Region_ID VARCHAR(30) NOT NULL,
        Region NVARCHAR(100) NULL,
        [State] NVARCHAR(100) NULL,
        City NVARCHAR(100) NULL,

        CONSTRAINT PK_dim_regions
            PRIMARY KEY (Region_ID)
    );
END;
GO

-- ============================================================
-- 4. SALESPERSON DIMENSION
-- ============================================================

IF OBJECT_ID('raw.dim_salespersons', 'U') IS NULL
BEGIN
    CREATE TABLE raw.dim_salespersons (
        Salesperson_ID VARCHAR(30) NOT NULL,
        Salesperson_Name NVARCHAR(200) NULL,
        Region_ID VARCHAR(30) NULL,
        Experience_Years INT NULL,
        Team NVARCHAR(100) NULL,

        CONSTRAINT PK_dim_salespersons
            PRIMARY KEY (Salesperson_ID)
    );
END;
GO

-- ============================================================
-- FINAL DIMENSION TABLE VALIDATION
-- ============================================================

SELECT
    s.name AS Schema_Name,
    t.name AS Table_Name,
    COUNT(c.column_id) AS Column_Count
FROM sys.tables AS t
JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
JOIN sys.columns AS c
    ON t.object_id = c.object_id
WHERE s.name = 'raw'
GROUP BY
    s.name,
    t.name
ORDER BY
    t.name;
GO


USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 4: CREATE FACT TABLES
-- ============================================================

-- 1. SALES FACT TABLE

IF OBJECT_ID('raw.fact_sales', 'U') IS NULL
BEGIN
    CREATE TABLE raw.fact_sales (
        Order_ID VARCHAR(30) NOT NULL,
        Order_Date DATE NULL,
        Customer_ID VARCHAR(30) NULL,
        Product_ID VARCHAR(30) NULL,
        Region_ID VARCHAR(30) NULL,
        Salesperson_ID VARCHAR(30) NULL,
        Sales_Channel NVARCHAR(100) NULL,
        Quantity INT NULL,
        Unit_Price DECIMAL(18,4) NULL,
        Discount_Pct DECIMAL(18,6) NULL,
        Gross_Sales DECIMAL(18,4) NULL,
        Discount_Amount DECIMAL(18,4) NULL,
        Net_Revenue DECIMAL(18,4) NULL,
        COGS DECIMAL(18,4) NULL,
        Gross_Profit DECIMAL(18,4) NULL,
        Shipping_Cost DECIMAL(18,4) NULL,
        Operating_Profit DECIMAL(18,4) NULL,
        Payment_Method NVARCHAR(100) NULL,
        Order_Status NVARCHAR(50) NULL,

        CONSTRAINT PK_fact_sales
            PRIMARY KEY (Order_ID)
    );
END;
GO

-- 2. RETURNS FACT TABLE

IF OBJECT_ID('raw.fact_returns', 'U') IS NULL
BEGIN
    CREATE TABLE raw.fact_returns (
        Return_ID VARCHAR(30) NOT NULL,
        Order_ID VARCHAR(30) NULL,
        Order_Date DATE NULL,
        Product_ID VARCHAR(30) NULL,
        Customer_ID VARCHAR(30) NULL,
        Region_ID VARCHAR(30) NULL,
        Return_Date DATE NULL,
        Return_Reason NVARCHAR(200) NULL,
        Refund_Amount DECIMAL(18,4) NULL,

        CONSTRAINT PK_fact_returns
            PRIMARY KEY (Return_ID)
    );
END;
GO

-- 3. TARGETS FACT TABLE

IF OBJECT_ID('raw.fact_targets', 'U') IS NULL
BEGIN
    CREATE TABLE raw.fact_targets (
        Target_ID VARCHAR(30) NOT NULL,
        Month_Start DATE NULL,
        Region_ID VARCHAR(30) NULL,
        Revenue_Target DECIMAL(18,4) NULL,
        Profit_Target DECIMAL(18,4) NULL,

        CONSTRAINT PK_fact_targets
            PRIMARY KEY (Target_ID),

        CONSTRAINT UQ_fact_targets_Month_Region
            UNIQUE (Month_Start, Region_ID)
    );
END;
GO

-- ============================================================
-- STEP 4: FACT TABLE VALIDATION
-- ============================================================

SELECT
    s.name AS Schema_Name,
    t.name AS Table_Name,
    COUNT(c.column_id) AS Column_Count
FROM sys.tables AS t
JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
JOIN sys.columns AS c
    ON t.object_id = c.object_id
WHERE s.name = 'raw'
  AND t.name IN (
      'fact_sales',
      'fact_returns',
      'fact_targets'
  )
GROUP BY
    s.name,
    t.name
ORDER BY
    t.name;
GO



USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 5: CREATE FOREIGN-KEY RELATIONSHIPS
-- ============================================================

-- Customer -> Region
ALTER TABLE raw.dim_customers
ADD CONSTRAINT FK_Customers_Regions
FOREIGN KEY (Region_ID)
REFERENCES raw.dim_regions (Region_ID);
GO

-- Salesperson -> Region
ALTER TABLE raw.dim_salespersons
ADD CONSTRAINT FK_Salespersons_Regions
FOREIGN KEY (Region_ID)
REFERENCES raw.dim_regions (Region_ID);
GO

-- Sales -> Customer
ALTER TABLE raw.fact_sales
ADD CONSTRAINT FK_Sales_Customers
FOREIGN KEY (Customer_ID)
REFERENCES raw.dim_customers (Customer_ID);
GO

-- Sales -> Product
ALTER TABLE raw.fact_sales
ADD CONSTRAINT FK_Sales_Products
FOREIGN KEY (Product_ID)
REFERENCES raw.dim_products (Product_ID);
GO

-- Sales -> Region
ALTER TABLE raw.fact_sales
ADD CONSTRAINT FK_Sales_Regions
FOREIGN KEY (Region_ID)
REFERENCES raw.dim_regions (Region_ID);
GO

-- Sales -> Salesperson
ALTER TABLE raw.fact_sales
ADD CONSTRAINT FK_Sales_Salespersons
FOREIGN KEY (Salesperson_ID)
REFERENCES raw.dim_salespersons (Salesperson_ID);
GO

-- Returns -> Sales
ALTER TABLE raw.fact_returns
ADD CONSTRAINT FK_Returns_Sales
FOREIGN KEY (Order_ID)
REFERENCES raw.fact_sales (Order_ID);
GO

-- Returns -> Product
ALTER TABLE raw.fact_returns
ADD CONSTRAINT FK_Returns_Products
FOREIGN KEY (Product_ID)
REFERENCES raw.dim_products (Product_ID);
GO

-- Returns -> Customer
ALTER TABLE raw.fact_returns
ADD CONSTRAINT FK_Returns_Customers
FOREIGN KEY (Customer_ID)
REFERENCES raw.dim_customers (Customer_ID);
GO

-- Returns -> Region
ALTER TABLE raw.fact_returns
ADD CONSTRAINT FK_Returns_Regions
FOREIGN KEY (Region_ID)
REFERENCES raw.dim_regions (Region_ID);
GO

-- Targets -> Region
ALTER TABLE raw.fact_targets
ADD CONSTRAINT FK_Targets_Regions
FOREIGN KEY (Region_ID)
REFERENCES raw.dim_regions (Region_ID);
GO

-- ============================================================
-- VALIDATE FOREIGN KEYS
-- ============================================================

SELECT
    fk.name AS Foreign_Key_Name,
    OBJECT_SCHEMA_NAME(fk.parent_object_id)
        + '.'
        + OBJECT_NAME(fk.parent_object_id)
        AS Child_Table,
    OBJECT_SCHEMA_NAME(fk.referenced_object_id)
        + '.'
        + OBJECT_NAME(fk.referenced_object_id)
        AS Parent_Table,
    CASE
        WHEN fk.is_disabled = 0
         AND fk.is_not_trusted = 0
        THEN 'PASS'
        ELSE 'REVIEW'
    END AS Validation_Status
FROM sys.foreign_keys AS fk
WHERE OBJECT_SCHEMA_NAME(fk.parent_object_id) = 'raw'
ORDER BY Child_Table, Foreign_Key_Name;
GO


USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 6: FINAL DATABASE DESIGN VALIDATION
-- ============================================================

DECLARE @Validation TABLE (
    Validation_Category VARCHAR(100),
    Validation_Name VARCHAR(150),
    Validation_Status VARCHAR(10)
);

-- 1. Validate all eight tables and column counts

DECLARE @ExpectedTables TABLE (
    Table_Name SYSNAME,
    Expected_Columns INT
);

INSERT INTO @ExpectedTables
VALUES
    ('dim_customers', 6),
    ('dim_date', 9),
    ('dim_products', 7),
    ('dim_regions', 4),
    ('dim_salespersons', 5),
    ('fact_returns', 9),
    ('fact_sales', 19),
    ('fact_targets', 5);

INSERT INTO @Validation
SELECT
    'Table Structure',
    e.Table_Name,
    CASE
        WHEN COUNT(c.column_id) = e.Expected_Columns
        THEN 'PASS'
        ELSE 'FAIL'
    END
FROM @ExpectedTables e
LEFT JOIN sys.tables t
    ON t.name = e.Table_Name
   AND t.schema_id = SCHEMA_ID('raw')
LEFT JOIN sys.columns c
    ON c.object_id = t.object_id
GROUP BY
    e.Table_Name,
    e.Expected_Columns;

-- 2. Validate primary keys

INSERT INTO @Validation
SELECT
    'Primary Keys',
    'Eight primary keys exist',
    CASE
        WHEN COUNT(*) = 8
        THEN 'PASS'
        ELSE 'FAIL'
    END
FROM sys.key_constraints kc
JOIN sys.tables t
    ON kc.parent_object_id = t.object_id
WHERE kc.type = 'PK'
  AND t.schema_id = SCHEMA_ID('raw')
  AND t.name IN (
      SELECT Table_Name FROM @ExpectedTables
  );

-- 3. Validate foreign keys

INSERT INTO @Validation
SELECT
    'Foreign Keys',
    'Eleven enabled and trusted foreign keys',
    CASE
        WHEN COUNT(*) = 11
         AND SUM(
             CASE
                 WHEN is_disabled = 0
                  AND is_not_trusted = 0
                 THEN 1 ELSE 0
             END
         ) = 11
        THEN 'PASS'
        ELSE 'FAIL'
    END
FROM sys.foreign_keys
WHERE SCHEMA_NAME(
    OBJECTPROPERTY(parent_object_id, 'SchemaId')
) = 'raw';

-- 4. Validate target uniqueness constraint

INSERT INTO @Validation
SELECT
    'Unique Constraints',
    'Monthly region target uniqueness',
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM sys.key_constraints
            WHERE name = 'UQ_fact_targets_Month_Region'
              AND parent_object_id =
                  OBJECT_ID('raw.fact_targets')
              AND type = 'UQ'
        )
        THEN 'PASS'
        ELSE 'FAIL'
    END;

-- 5. Validate that all eight tables are empty

DECLARE @NonEmptyTables INT = 0;

SELECT @NonEmptyTables = COUNT(*)
FROM sys.partitions p
JOIN sys.tables t
    ON p.object_id = t.object_id
WHERE t.schema_id = SCHEMA_ID('raw')
  AND p.index_id IN (0, 1)
  AND p.rows > 0;

INSERT INTO @Validation
VALUES (
    'Data Loading Readiness',
    'All raw tables empty',
    CASE
        WHEN @NonEmptyTables = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END
);

-- 6. Display detailed results

SELECT
    Validation_Category,
    Validation_Name,
    Validation_Status
FROM @Validation
ORDER BY
    Validation_Category,
    Validation_Name;

-- 7. Final summary

SELECT
    COUNT(*) AS Total_Checks,
    SUM(
        CASE WHEN Validation_Status = 'PASS'
        THEN 1 ELSE 0 END
    ) AS Passed,
    SUM(
        CASE WHEN Validation_Status = 'FAIL'
        THEN 1 ELSE 0 END
    ) AS Failed,
    CASE
        WHEN SUM(
            CASE WHEN Validation_Status = 'FAIL'
            THEN 1 ELSE 0 END
        ) = 0
        THEN 'PASS'
        ELSE 'REVIEW REQUIRED'
    END AS Overall_Status
FROM @Validation;
GO
