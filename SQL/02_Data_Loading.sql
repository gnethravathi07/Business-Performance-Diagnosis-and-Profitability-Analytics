
-- ============================================================
-- PROJECT: BUSINESS PERFORMANCE DIAGNOSIS
-- PHASE 2: SQL SERVER
-- FILE: 02_Data_Loading.sql
-- STEP 1: CHECK SERVER AND DATABASE
-- ============================================================

USE Business_Performance_Analytics;
GO

SELECT
    @@SERVERNAME AS Server_Name,
    SERVERPROPERTY('MachineName') AS Machine_Name,
    SERVERPROPERTY('InstanceName') AS Instance_Name,
    SERVERPROPERTY('Edition') AS SQL_Server_Edition,
    DB_NAME() AS Current_Database;
GO


USE Business_Performance_Analytics;
GO

-- Check existing records
SELECT COUNT(*) AS Rows_Before_Load
FROM raw.dim_regions;
GO

-- Load the region dataset
BULK INSERT raw.dim_regions
FROM 'C:\Users\Admin\OneDrive\Documents\Business_Performance_Diagnosis & Profitability_Analytics\data\dim_regions.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);
GO

-- Validate loading
SELECT
    COUNT(*) AS Total_Regions,
    COUNT(DISTINCT Region_ID) AS Unique_Region_IDs
FROM raw.dim_regions;
GO

SELECT TOP (12) *
FROM raw.dim_regions
ORDER BY Region_ID;
GO


USE Business_Performance_Analytics;
GO

SELECT
    COUNT(*) AS Total_Regions,
    COUNT(DISTINCT Region_ID) AS Unique_Region_IDs
FROM raw.dim_regions;
GO

SELECT TOP (12)
    Region_ID,
    Region,
    [State],
    City
FROM raw.dim_regions
ORDER BY Region_ID;
GO



USE Business_Performance_Analytics;
GO

-- 1. Verify total and unique region records
SELECT
    COUNT(*) AS Total_Regions,
    COUNT(DISTINCT Region_ID) AS Unique_Region_IDs,
    COUNT(*) - COUNT(DISTINCT Region_ID) AS Duplicate_Count
FROM raw.dim_regions;
GO

-- 2. Inspect the actual region data
SELECT
    Region_ID,
    Region,
    [State],
    City
FROM raw.dim_regions
ORDER BY Region_ID;
GO




USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 3: LOAD DATE DIMENSION USING STAGING
-- ============================================================

-- 1. Create temporary staging table

DROP TABLE IF EXISTS #Date_Staging;

CREATE TABLE #Date_Staging (
    [Date] VARCHAR(30),
    Date_ID VARCHAR(30),
    [Year] VARCHAR(10),
    [Quarter] VARCHAR(10),
    Month_No VARCHAR(10),
    Month_Name VARCHAR(20),
    Year_Month VARCHAR(10),
    [Weekday] VARCHAR(20),
    Is_Weekend VARCHAR(20)
);

-- 2. Load original CSV into staging

BULK INSERT #Date_Staging
FROM 'C:\Users\Admin\OneDrive\Documents\Business_Performance_Diagnosis & Profitability_Analytics\data\dim_date.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

-- 3. Validate staged records

SELECT
    COUNT(*) AS Staging_Rows
FROM #Date_Staging;

SELECT
    TRIM(Is_Weekend) AS Weekend_Value,
    COUNT(*) AS Total_Records
FROM #Date_Staging
GROUP BY TRIM(Is_Weekend);

-- 4. Validate values before inserting

IF (SELECT COUNT(*) FROM #Date_Staging) <> 1369
    THROW 50001, 'Unexpected date staging row count.', 1;

IF EXISTS (
    SELECT 1
    FROM #Date_Staging
    WHERE TRY_CONVERT(DATE, [Date], 23) IS NULL
       OR TRY_CONVERT(INT, Date_ID) IS NULL
       OR TRY_CONVERT(INT, [Year]) IS NULL
       OR TRY_CONVERT(INT, Month_No) IS NULL
       OR LOWER(TRIM(Is_Weekend)) NOT IN ('true', 'false')
)
    THROW 50002, 'Invalid date staging values.', 1;

-- 5. Insert converted records into destination

IF NOT EXISTS (SELECT 1 FROM raw.dim_date)
BEGIN
    INSERT INTO raw.dim_date (
        [Date],
        Date_ID,
        [Year],
        [Quarter],
        Month_No,
        Month_Name,
        Year_Month,
        [Weekday],
        Is_Weekend
    )
    SELECT
        CONVERT(DATE, [Date], 23),
        CONVERT(INT, Date_ID),
        CONVERT(INT, [Year]),
        [Quarter],
        CONVERT(INT, Month_No),
        Month_Name,
        Year_Month,
        [Weekday],
        CASE
            WHEN LOWER(TRIM(Is_Weekend)) = 'true' THEN 1
            WHEN LOWER(TRIM(Is_Weekend)) = 'false' THEN 0
        END
    FROM #Date_Staging;
END;

-- ============================================================
-- FINAL VALIDATION
-- ============================================================

SELECT
    COUNT(*) AS Total_Dates,
    COUNT(DISTINCT Date_ID) AS Unique_Date_IDs,
    COUNT(DISTINCT [Date]) AS Unique_Dates,
    MIN([Date]) AS Minimum_Date,
    MAX([Date]) AS Maximum_Date,
    SUM(CASE WHEN Is_Weekend = 1 THEN 1 ELSE 0 END)
        AS Weekend_Days,
    SUM(CASE WHEN Is_Weekend = 0 THEN 1 ELSE 0 END)
        AS Weekdays
FROM raw.dim_date;

SELECT TOP (10)
    [Date],
    Date_ID,
    [Year],
    [Quarter],
    Month_No,
    Month_Name,
    Year_Month,
    [Weekday],
    Is_Weekend
FROM raw.dim_date
ORDER BY [Date];

-- Remove temporary staging table
DROP TABLE IF EXISTS #Date_Staging;
GO


USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 4A: INSPECT PRODUCT DATA BEFORE LOADING
-- ============================================================

DROP TABLE IF EXISTS #Product_Staging;

CREATE TABLE #Product_Staging (
    Product_ID NVARCHAR(100),
    Category NVARCHAR(200),
    Subcategory NVARCHAR(200),
    Brand NVARCHAR(200),
    Product_Name NVARCHAR(500),
    List_Price NVARCHAR(100),
    Unit_Cost NVARCHAR(100)
);

BULK INSERT #Product_Staging
FROM 'C:\Users\Admin\OneDrive\Documents\Business_Performance_Diagnosis & Profitability_Analytics\data\dim_products.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

-- Inspect staged record count and numeric conversions
SELECT
    COUNT(*) AS Staging_Rows,
    COUNT(DISTINCT Product_ID) AS Unique_Product_IDs,
    SUM(
        CASE
            WHEN TRY_CONVERT(DECIMAL(18,4), TRIM(List_Price))
                 IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_List_Prices,
    SUM(
        CASE
            WHEN TRY_CONVERT(DECIMAL(18,4), TRIM(Unit_Cost))
                 IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Unit_Costs
FROM #Product_Staging;

SELECT TOP (10) *
FROM #Product_Staging
ORDER BY Product_ID;

DROP TABLE IF EXISTS #Product_Staging;
GO



USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 4B: LOAD PRODUCT DIMENSION
-- ============================================================

-- 1. Check destination before loading

SELECT COUNT(*) AS Rows_Before_Load
FROM raw.dim_products;

-- 2. Create temporary staging table

DROP TABLE IF EXISTS #Product_Staging;

CREATE TABLE #Product_Staging (
    Product_ID NVARCHAR(100),
    Category NVARCHAR(200),
    Subcategory NVARCHAR(200),
    Brand NVARCHAR(200),
    Product_Name NVARCHAR(500),
    List_Price NVARCHAR(100),
    Unit_Cost NVARCHAR(100)
);

-- 3. Load original CSV into staging

BULK INSERT #Product_Staging
FROM 'C:\Users\Admin\OneDrive\Documents\Business_Performance_Diagnosis & Profitability_Analytics\data\dim_products.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

-- 4. Validate staging data before insertion

IF (SELECT COUNT(*) FROM #Product_Staging) <> 400
    THROW 50001, 'Unexpected product row count.', 1;

IF EXISTS (
    SELECT 1
    FROM #Product_Staging
    WHERE TRY_CONVERT(DECIMAL(18,4), TRIM(List_Price)) IS NULL
       OR TRY_CONVERT(DECIMAL(18,4), TRIM(Unit_Cost)) IS NULL
)
    THROW 50002, 'Invalid product price or cost.', 1;

-- 5. Insert into final table only if empty

IF NOT EXISTS (SELECT 1 FROM raw.dim_products)
BEGIN
    INSERT INTO raw.dim_products (
        Product_ID,
        Category,
        Subcategory,
        Brand,
        Product_Name,
        List_Price,
        Unit_Cost
    )
    SELECT
        TRIM(Product_ID),
        TRIM(Category),
        TRIM(Subcategory),
        TRIM(Brand),
        TRIM(Product_Name),
        CONVERT(DECIMAL(18,4), TRIM(List_Price)),
        CONVERT(DECIMAL(18,4), TRIM(Unit_Cost))
    FROM #Product_Staging;
END;

-- ============================================================
-- 6. FINAL PRODUCT VALIDATION
-- ============================================================

SELECT
    COUNT(*) AS Total_Products,
    COUNT(DISTINCT Product_ID) AS Unique_Product_IDs,
    SUM(
        CASE WHEN List_Price IS NULL THEN 1 ELSE 0 END
    ) AS Missing_List_Prices,
    SUM(
        CASE WHEN Unit_Cost IS NULL THEN 1 ELSE 0 END
    ) AS Missing_Unit_Costs,
    MIN(List_Price) AS Minimum_List_Price,
    MAX(List_Price) AS Maximum_List_Price,
    MIN(Unit_Cost) AS Minimum_Unit_Cost,
    MAX(Unit_Cost) AS Maximum_Unit_Cost
FROM raw.dim_products;

SELECT TOP (10)
    Product_ID,
    Category,
    Subcategory,
    Brand,
    Product_Name,
    List_Price,
    Unit_Cost
FROM raw.dim_products
ORDER BY Product_ID;

-- 7. Remove temporary staging table

DROP TABLE IF EXISTS #Product_Staging;
GO



USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 5: LOAD CUSTOMER DIMENSION
-- ============================================================

-- 1. Check destination table

SELECT COUNT(*) AS Rows_Before_Load
FROM raw.dim_customers;

-- 2. Create temporary staging table

DROP TABLE IF EXISTS #Customer_Staging;

CREATE TABLE #Customer_Staging (
    Customer_ID NVARCHAR(100),
    Customer_Name NVARCHAR(200),
    Segment NVARCHAR(100),
    Industry NVARCHAR(100),
    Region_ID NVARCHAR(100),
    Signup_Date NVARCHAR(50)
);

-- 3. Load original customer CSV

BULK INSERT #Customer_Staging
FROM 'C:\Users\Admin\OneDrive\Documents\Business_Performance_Diagnosis & Profitability_Analytics\data\dim_customers.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

-- ============================================================
-- 4. VALIDATE STAGING DATA
-- ============================================================

SELECT
    COUNT(*) AS Staging_Rows,
    COUNT(DISTINCT Customer_ID) AS Unique_Customers,
    SUM(
        CASE
            WHEN TRY_CONVERT(
                DATE, TRIM(Signup_Date), 23
            ) IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Signup_Dates
FROM #Customer_Staging;

-- Check customer-region relationships

SELECT
    COUNT(*) AS Invalid_Region_References
FROM #Customer_Staging AS c
LEFT JOIN raw.dim_regions AS r
    ON TRIM(c.Region_ID) = r.Region_ID
WHERE r.Region_ID IS NULL;

-- ============================================================
-- 5. STOP IF SOURCE VALIDATION FAILS
-- ============================================================

IF (SELECT COUNT(*) FROM #Customer_Staging) <> 4000
    THROW 50001, 'Unexpected customer row count.', 1;

IF EXISTS (
    SELECT Customer_ID
    FROM #Customer_Staging
    GROUP BY Customer_ID
    HAVING COUNT(*) > 1
)
    THROW 50002, 'Duplicate customer IDs detected.', 1;

IF EXISTS (
    SELECT 1
    FROM #Customer_Staging
    WHERE TRY_CONVERT(
        DATE, TRIM(Signup_Date), 23
    ) IS NULL
)
    THROW 50003, 'Invalid customer signup dates.', 1;

IF EXISTS (
    SELECT 1
    FROM #Customer_Staging AS c
    LEFT JOIN raw.dim_regions AS r
        ON TRIM(c.Region_ID) = r.Region_ID
    WHERE r.Region_ID IS NULL
)
    THROW 50004, 'Invalid customer-region references.', 1;

-- ============================================================
-- 6. INSERT VALIDATED CUSTOMERS
-- ============================================================

IF NOT EXISTS (SELECT 1 FROM raw.dim_customers)
BEGIN
    INSERT INTO raw.dim_customers (
        Customer_ID,
        Customer_Name,
        Segment,
        Industry,
        Region_ID,
        Signup_Date
    )
    SELECT
        TRIM(Customer_ID),
        TRIM(Customer_Name),
        TRIM(Segment),
        TRIM(Industry),
        TRIM(Region_ID),
        CONVERT(DATE, TRIM(Signup_Date), 23)
    FROM #Customer_Staging;
END;

-- ============================================================
-- 7. FINAL CUSTOMER VALIDATION
-- ============================================================

SELECT
    COUNT(*) AS Total_Customers,
    COUNT(DISTINCT Customer_ID) AS Unique_Customers,
    COUNT(DISTINCT Region_ID) AS Regions_Represented,
    SUM(
        CASE WHEN Signup_Date IS NULL
        THEN 1 ELSE 0 END
    ) AS Missing_Signup_Dates
FROM raw.dim_customers;

SELECT TOP (10)
    Customer_ID,
    Customer_Name,
    Segment,
    Industry,
    Region_ID,
    Signup_Date
FROM raw.dim_customers
ORDER BY Customer_ID;

-- 8. Remove temporary staging table

DROP TABLE IF EXISTS #Customer_Staging;
GO






USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 6: LOAD SALESPERSON DIMENSION
-- ============================================================

-- 1. Check destination before loading

SELECT COUNT(*) AS Rows_Before_Load
FROM raw.dim_salespersons;

-- 2. Create temporary staging table

DROP TABLE IF EXISTS #Salesperson_Staging;

CREATE TABLE #Salesperson_Staging (
    Salesperson_ID NVARCHAR(100),
    Salesperson_Name NVARCHAR(200),
    Region_ID NVARCHAR(100),
    Experience_Years NVARCHAR(50),
    Team NVARCHAR(100)
);

-- 3. Load original CSV into staging

BULK INSERT #Salesperson_Staging
FROM 'C:\Users\Admin\OneDrive\Documents\Business_Performance_Diagnosis & Profitability_Analytics\data\dim_salespersons.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

-- ============================================================
-- 4. STAGING VALIDATION
-- ============================================================

SELECT
    COUNT(*) AS Staging_Rows,
    COUNT(DISTINCT Salesperson_ID) AS Unique_Salesperson_IDs,
    SUM(
        CASE
            WHEN TRY_CONVERT(
                INT, TRIM(Experience_Years)
            ) IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Experience_Values
FROM #Salesperson_Staging;

-- Check region references

SELECT
    COUNT(*) AS Invalid_Region_References
FROM #Salesperson_Staging AS s
LEFT JOIN raw.dim_regions AS r
    ON TRIM(s.Region_ID) = r.Region_ID
WHERE r.Region_ID IS NULL;

-- ============================================================
-- 5. STOP IF VALIDATION FAILS
-- ============================================================

IF (SELECT COUNT(*) FROM #Salesperson_Staging) <> 96
    THROW 50001, 'Unexpected salesperson row count.', 1;

IF EXISTS (
    SELECT Salesperson_ID
    FROM #Salesperson_Staging
    GROUP BY Salesperson_ID
    HAVING COUNT(*) > 1
)
    THROW 50002, 'Duplicate salesperson IDs detected.', 1;

IF EXISTS (
    SELECT 1
    FROM #Salesperson_Staging
    WHERE TRY_CONVERT(
        INT, TRIM(Experience_Years)
    ) IS NULL
)
    THROW 50003, 'Invalid experience values.', 1;

IF EXISTS (
    SELECT 1
    FROM #Salesperson_Staging AS s
    LEFT JOIN raw.dim_regions AS r
        ON TRIM(s.Region_ID) = r.Region_ID
    WHERE r.Region_ID IS NULL
)
    THROW 50004, 'Invalid salesperson-region references.', 1;

-- ============================================================
-- 6. INSERT VALIDATED SALESPERSON RECORDS
-- ============================================================

IF NOT EXISTS (SELECT 1 FROM raw.dim_salespersons)
BEGIN
    INSERT INTO raw.dim_salespersons (
        Salesperson_ID,
        Salesperson_Name,
        Region_ID,
        Experience_Years,
        Team
    )
    SELECT
        TRIM(Salesperson_ID),
        TRIM(Salesperson_Name),
        TRIM(Region_ID),
        CONVERT(INT, TRIM(Experience_Years)),
        TRIM(Team)
    FROM #Salesperson_Staging;
END;

-- ============================================================
-- 7. FINAL VALIDATION
-- ============================================================

SELECT
    COUNT(*) AS Total_Salespersons,
    COUNT(DISTINCT Salesperson_ID) AS Unique_Salesperson_IDs,
    COUNT(DISTINCT Region_ID) AS Regions_Represented,
    SUM(
        CASE WHEN Experience_Years IS NULL
        THEN 1 ELSE 0 END
    ) AS Missing_Experience_Values,
    MIN(Experience_Years) AS Minimum_Experience,
    MAX(Experience_Years) AS Maximum_Experience
FROM raw.dim_salespersons;

SELECT TOP (10)
    Salesperson_ID,
    Salesperson_Name,
    Region_ID,
    Experience_Years,
    Team
FROM raw.dim_salespersons
ORDER BY Salesperson_ID;

-- 8. Remove temporary staging table

DROP TABLE IF EXISTS #Salesperson_Staging;
GO





USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 7A: INSPECT SALES CSV BEFORE LOADING
-- ============================================================

DROP TABLE IF EXISTS #Sales_Staging;

CREATE TABLE #Sales_Staging (
    Order_ID NVARCHAR(100),
    Order_Date NVARCHAR(50),
    Customer_ID NVARCHAR(100),
    Product_ID NVARCHAR(100),
    Region_ID NVARCHAR(100),
    Salesperson_ID NVARCHAR(100),
    Sales_Channel NVARCHAR(100),
    Quantity NVARCHAR(50),
    Unit_Price NVARCHAR(100),
    Discount_Pct NVARCHAR(100),
    Gross_Sales NVARCHAR(100),
    Discount_Amount NVARCHAR(100),
    Net_Revenue NVARCHAR(100),
    COGS NVARCHAR(100),
    Gross_Profit NVARCHAR(100),
    Shipping_Cost NVARCHAR(100),
    Operating_Profit NVARCHAR(100),
    Payment_Method NVARCHAR(100),
    Order_Status NVARCHAR(100)
);

BULK INSERT #Sales_Staging
FROM 'C:\Users\Admin\OneDrive\Documents\Business_Performance_Diagnosis & Profitability_Analytics\data\fact_sales.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

-- ============================================================
-- STAGING VALIDATION
-- ============================================================

SELECT
    COUNT(*) AS Staging_Rows,
    COUNT(DISTINCT Order_ID) AS Unique_Order_IDs,

    SUM(
        CASE
            WHEN TRY_CONVERT(DATE, TRIM(Order_Date), 23)
                 IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Order_Dates,

    SUM(
        CASE
            WHEN TRY_CONVERT(INT, TRIM(Quantity))
                 IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Quantities,

    SUM(
        CASE
            WHEN TRY_CONVERT(
                DECIMAL(18,4), TRIM(Net_Revenue)
            ) IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Net_Revenue,

    SUM(
        CASE
            WHEN TRY_CONVERT(
                DECIMAL(18,4), TRIM(Operating_Profit)
            ) IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Operating_Profit

FROM #Sales_Staging;

-- Check original order statuses

SELECT
    TRIM(Order_Status) AS Order_Status,
    COUNT(*) AS Total_Orders
FROM #Sales_Staging
GROUP BY TRIM(Order_Status)
ORDER BY Order_Status;

-- Check foreign-key references

SELECT
    SUM(CASE WHEN c.Customer_ID IS NULL THEN 1 ELSE 0 END)
        AS Invalid_Customer_References,
    SUM(CASE WHEN p.Product_ID IS NULL THEN 1 ELSE 0 END)
        AS Invalid_Product_References,
    SUM(CASE WHEN r.Region_ID IS NULL THEN 1 ELSE 0 END)
        AS Invalid_Region_References,
    SUM(CASE WHEN sp.Salesperson_ID IS NULL THEN 1 ELSE 0 END)
        AS Invalid_Salesperson_References
FROM #Sales_Staging AS s
LEFT JOIN raw.dim_customers AS c
    ON TRIM(s.Customer_ID) = c.Customer_ID
LEFT JOIN raw.dim_products AS p
    ON TRIM(s.Product_ID) = p.Product_ID
LEFT JOIN raw.dim_regions AS r
    ON TRIM(s.Region_ID) = r.Region_ID
LEFT JOIN raw.dim_salespersons AS sp
    ON TRIM(s.Salesperson_ID) = sp.Salesperson_ID;

-- Inspect sample records

SELECT TOP (10) *
FROM #Sales_Staging
ORDER BY Order_ID;

DROP TABLE IF EXISTS #Sales_Staging;
GO





USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 7B: LOAD SALES FACT TABLE
-- ============================================================

SET XACT_ABORT ON;

-- 1. Check destination table
SELECT COUNT(*) AS Rows_Before_Load
FROM raw.fact_sales;

-- 2. Create temporary staging table
DROP TABLE IF EXISTS #Sales_Staging;

CREATE TABLE #Sales_Staging (
    Order_ID NVARCHAR(100),
    Order_Date NVARCHAR(50),
    Customer_ID NVARCHAR(100),
    Product_ID NVARCHAR(100),
    Region_ID NVARCHAR(100),
    Salesperson_ID NVARCHAR(100),
    Sales_Channel NVARCHAR(100),
    Quantity NVARCHAR(50),
    Unit_Price NVARCHAR(100),
    Discount_Pct NVARCHAR(100),
    Gross_Sales NVARCHAR(100),
    Discount_Amount NVARCHAR(100),
    Net_Revenue NVARCHAR(100),
    COGS NVARCHAR(100),
    Gross_Profit NVARCHAR(100),
    Shipping_Cost NVARCHAR(100),
    Operating_Profit NVARCHAR(100),
    Payment_Method NVARCHAR(100),
    Order_Status NVARCHAR(100)
);

-- 3. Load original CSV
BULK INSERT #Sales_Staging
FROM 'C:\Users\Admin\OneDrive\Documents\Business_Performance_Diagnosis & Profitability_Analytics\data\fact_sales.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

-- 4. Validate all numeric and date columns
IF (SELECT COUNT(*) FROM #Sales_Staging) <> 75000
    THROW 50001, 'Unexpected sales row count.', 1;

IF EXISTS (
    SELECT 1
    FROM #Sales_Staging
    GROUP BY TRIM(Order_ID)
    HAVING COUNT(*) > 1
)
    THROW 50002, 'Duplicate sales order IDs.', 1;

IF EXISTS (
    SELECT 1
    FROM #Sales_Staging
    WHERE TRY_CONVERT(DATE, TRIM(Order_Date), 23) IS NULL
       OR TRY_CONVERT(INT, TRIM(Quantity)) IS NULL
       OR TRY_CONVERT(DECIMAL(18,4), TRIM(Unit_Price)) IS NULL
       OR TRY_CONVERT(DECIMAL(18,6), TRIM(Discount_Pct)) IS NULL
       OR TRY_CONVERT(DECIMAL(18,4), TRIM(Gross_Sales)) IS NULL
       OR TRY_CONVERT(DECIMAL(18,4), TRIM(Discount_Amount)) IS NULL
       OR TRY_CONVERT(DECIMAL(18,4), TRIM(Net_Revenue)) IS NULL
       OR TRY_CONVERT(DECIMAL(18,4), TRIM(COGS)) IS NULL
       OR TRY_CONVERT(DECIMAL(18,4), TRIM(Gross_Profit)) IS NULL
       OR TRY_CONVERT(DECIMAL(18,4), TRIM(Shipping_Cost)) IS NULL
       OR TRY_CONVERT(DECIMAL(18,4), TRIM(Operating_Profit)) IS NULL
)
    THROW 50003, 'Invalid sales financial or date values.', 1;

-- 5. Validate foreign-key relationships
IF EXISTS (
    SELECT 1
    FROM #Sales_Staging s
    LEFT JOIN raw.dim_customers c
        ON TRIM(s.Customer_ID) = c.Customer_ID
    LEFT JOIN raw.dim_products p
        ON TRIM(s.Product_ID) = p.Product_ID
    LEFT JOIN raw.dim_regions r
        ON TRIM(s.Region_ID) = r.Region_ID
    LEFT JOIN raw.dim_salespersons sp
        ON TRIM(s.Salesperson_ID) = sp.Salesperson_ID
    WHERE c.Customer_ID IS NULL
       OR p.Product_ID IS NULL
       OR r.Region_ID IS NULL
       OR sp.Salesperson_ID IS NULL
)
    THROW 50004, 'Invalid sales foreign-key references.', 1;

-- 6. Insert validated sales records
BEGIN TRY
    BEGIN TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM raw.fact_sales)
    BEGIN
        INSERT INTO raw.fact_sales (
            Order_ID,
            Order_Date,
            Customer_ID,
            Product_ID,
            Region_ID,
            Salesperson_ID,
            Sales_Channel,
            Quantity,
            Unit_Price,
            Discount_Pct,
            Gross_Sales,
            Discount_Amount,
            Net_Revenue,
            COGS,
            Gross_Profit,
            Shipping_Cost,
            Operating_Profit,
            Payment_Method,
            Order_Status
        )
        SELECT
            TRIM(Order_ID),
            CONVERT(DATE, TRIM(Order_Date), 23),
            TRIM(Customer_ID),
            TRIM(Product_ID),
            TRIM(Region_ID),
            TRIM(Salesperson_ID),
            TRIM(Sales_Channel),
            CONVERT(INT, TRIM(Quantity)),
            CONVERT(DECIMAL(18,4), TRIM(Unit_Price)),
            CONVERT(DECIMAL(18,6), TRIM(Discount_Pct)),
            CONVERT(DECIMAL(18,4), TRIM(Gross_Sales)),
            CONVERT(DECIMAL(18,4), TRIM(Discount_Amount)),
            CONVERT(DECIMAL(18,4), TRIM(Net_Revenue)),
            CONVERT(DECIMAL(18,4), TRIM(COGS)),
            CONVERT(DECIMAL(18,4), TRIM(Gross_Profit)),
            CONVERT(DECIMAL(18,4), TRIM(Shipping_Cost)),
            CONVERT(DECIMAL(18,4), TRIM(Operating_Profit)),
            TRIM(Payment_Method),
            TRIM(Order_Status)
        FROM #Sales_Staging;
    END;

    IF (SELECT COUNT(*) FROM raw.fact_sales) <> 75000
        THROW 50005, 'Sales destination row count mismatch.', 1;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;

-- ============================================================
-- 7. FINAL SALES VALIDATION
-- ============================================================

SELECT
    COUNT(*) AS Total_Sales,
    COUNT(DISTINCT Order_ID) AS Unique_Order_IDs,
    MIN(Order_Date) AS Minimum_Order_Date,
    MAX(Order_Date) AS Maximum_Order_Date,
    SUM(Net_Revenue) AS Recorded_Net_Revenue,
    SUM(Operating_Profit) AS Recorded_Operating_Profit
FROM raw.fact_sales;

-- Completed versus cancelled sales
SELECT
    Order_Status,
    COUNT(*) AS Total_Orders,
    SUM(Net_Revenue) AS Recorded_Revenue,
    SUM(Operating_Profit) AS Recorded_Operating_Profit
FROM raw.fact_sales
GROUP BY Order_Status
ORDER BY Order_Status;

-- Validate completed-sales financial totals
SELECT
    SUM(Net_Revenue) AS Completed_Revenue,
    SUM(Gross_Profit) AS Completed_Gross_Profit,
    SUM(Operating_Profit) AS Completed_Operating_Profit
FROM raw.fact_sales
WHERE Order_Status = 'Completed';

-- Remove temporary staging
DROP TABLE IF EXISTS #Sales_Staging;
GO







USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 9A: INSPECT RETURNS CSV BEFORE LOADING
-- ============================================================

DROP TABLE IF EXISTS #Returns_Staging;

CREATE TABLE #Returns_Staging (
    Return_ID NVARCHAR(100),
    Order_ID NVARCHAR(100),
    Order_Date NVARCHAR(50),
    Product_ID NVARCHAR(100),
    Customer_ID NVARCHAR(100),
    Region_ID NVARCHAR(100),
    Return_Date NVARCHAR(50),
    Return_Reason NVARCHAR(200),
    Refund_Amount NVARCHAR(100)
);

-- Load original CSV into temporary staging
BULK INSERT #Returns_Staging
FROM 'C:\Users\Admin\OneDrive\Documents\Business_Performance_Diagnosis & Profitability_Analytics\data\fact_returns.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

-- ============================================================
-- 1. RECORD AND DATA TYPE VALIDATION
-- ============================================================

SELECT
    COUNT(*) AS Staging_Rows,
    COUNT(DISTINCT TRIM(Return_ID)) AS Unique_Return_IDs,
    COUNT(DISTINCT TRIM(Order_ID)) AS Unique_Order_IDs,

    SUM(
        CASE
            WHEN TRY_CONVERT(DATE, TRIM(Order_Date), 23)
                 IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Order_Dates,

    SUM(
        CASE
            WHEN TRY_CONVERT(DATE, TRIM(Return_Date), 23)
                 IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Return_Dates,

    SUM(
        CASE
            WHEN TRY_CONVERT(
                DECIMAL(18,4), TRIM(Refund_Amount)
            ) IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Refund_Amounts
FROM #Returns_Staging;

-- ============================================================
-- 2. FOREIGN-KEY VALIDATION
-- ============================================================

SELECT
    SUM(CASE WHEN s.Order_ID IS NULL THEN 1 ELSE 0 END)
        AS Invalid_Order_References,

    SUM(CASE WHEN p.Product_ID IS NULL THEN 1 ELSE 0 END)
        AS Invalid_Product_References,

    SUM(CASE WHEN c.Customer_ID IS NULL THEN 1 ELSE 0 END)
        AS Invalid_Customer_References,

    SUM(CASE WHEN r.Region_ID IS NULL THEN 1 ELSE 0 END)
        AS Invalid_Region_References

FROM #Returns_Staging AS rt

LEFT JOIN raw.fact_sales AS s
    ON TRIM(rt.Order_ID) = s.Order_ID

LEFT JOIN raw.dim_products AS p
    ON TRIM(rt.Product_ID) = p.Product_ID

LEFT JOIN raw.dim_customers AS c
    ON TRIM(rt.Customer_ID) = c.Customer_ID

LEFT JOIN raw.dim_regions AS r
    ON TRIM(rt.Region_ID) = r.Region_ID;

-- ============================================================
-- 3. RETURN DATE VALIDATION
-- ============================================================

SELECT
    SUM(
        CASE
            WHEN TRY_CONVERT(DATE, TRIM(Return_Date), 23)
               < TRY_CONVERT(DATE, TRIM(Order_Date), 23)
            THEN 1 ELSE 0
        END
    ) AS Returns_Before_Order_Date,

    SUM(
        CASE
            WHEN TRY_CONVERT(DATE, TRIM(Return_Date), 23)
               > '2026-10-14'
            THEN 1 ELSE 0
        END
    ) AS Future_Returns_As_Of_Cutoff,

    SUM(
        CASE
            WHEN TRY_CONVERT(DATE, TRIM(Return_Date), 23)
               > '2026-09-30'
            THEN 1 ELSE 0
        END
    ) AS Returns_Beyond_Sales_Period

FROM #Returns_Staging;

-- ============================================================
-- 4. RETURN REASON DISTRIBUTION
-- ============================================================

SELECT
    TRIM(Return_Reason) AS Return_Reason,
    COUNT(*) AS Total_Returns
FROM #Returns_Staging
GROUP BY TRIM(Return_Reason)
ORDER BY Total_Returns DESC;

-- ============================================================
-- 5. SAMPLE RECORDS
-- ============================================================

SELECT TOP (10) *
FROM #Returns_Staging
ORDER BY Return_ID;

DROP TABLE IF EXISTS #Returns_Staging;
GO






USE Business_Performance_Analytics;
GO

-- ============================================================
-- STEP 9B: LOAD RETURNS FACT TABLE
-- ============================================================

SET XACT_ABORT ON;

-- 1. Check destination before loading
SELECT COUNT(*) AS Rows_Before_Load
FROM raw.fact_returns;

-- 2. Create temporary staging table
DROP TABLE IF EXISTS #Returns_Staging;

CREATE TABLE #Returns_Staging (
    Return_ID NVARCHAR(100),
    Order_ID NVARCHAR(100),
    Order_Date NVARCHAR(50),
    Product_ID NVARCHAR(100),
    Customer_ID NVARCHAR(100),
    Region_ID NVARCHAR(100),
    Return_Date NVARCHAR(50),
    Return_Reason NVARCHAR(200),
    Refund_Amount NVARCHAR(100)
);

-- 3. Load original CSV
BULK INSERT #Returns_Staging
FROM 'C:\Users\Admin\OneDrive\Documents\Business_Performance_Diagnosis & Profitability_Analytics\data\fact_returns.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

-- ============================================================
-- 4. VALIDATE STAGING DATA
-- ============================================================

IF (SELECT COUNT(*) FROM #Returns_Staging) <> 3163
    THROW 50001, 'Unexpected returns row count.', 1;

IF EXISTS (
    SELECT TRIM(Return_ID)
    FROM #Returns_Staging
    GROUP BY TRIM(Return_ID)
    HAVING COUNT(*) > 1
)
    THROW 50002, 'Duplicate return IDs detected.', 1;

IF EXISTS (
    SELECT 1
    FROM #Returns_Staging
    WHERE TRY_CONVERT(DATE, TRIM(Order_Date), 23) IS NULL
       OR TRY_CONVERT(DATE, TRIM(Return_Date), 23) IS NULL
       OR TRY_CONVERT(
           DECIMAL(18,4), TRIM(Refund_Amount)
       ) IS NULL
)
    THROW 50003, 'Invalid return dates or refund amounts.', 1;

-- Validate foreign-key references
IF EXISTS (
    SELECT 1
    FROM #Returns_Staging rt
    LEFT JOIN raw.fact_sales s
        ON TRIM(rt.Order_ID) = s.Order_ID
    LEFT JOIN raw.dim_products p
        ON TRIM(rt.Product_ID) = p.Product_ID
    LEFT JOIN raw.dim_customers c
        ON TRIM(rt.Customer_ID) = c.Customer_ID
    LEFT JOIN raw.dim_regions r
        ON TRIM(rt.Region_ID) = r.Region_ID
    WHERE s.Order_ID IS NULL
       OR p.Product_ID IS NULL
       OR c.Customer_ID IS NULL
       OR r.Region_ID IS NULL
)
    THROW 50004, 'Invalid return foreign-key references.', 1;

-- Validate return chronology
IF EXISTS (
    SELECT 1
    FROM #Returns_Staging
    WHERE TRY_CONVERT(DATE, TRIM(Return_Date), 23)
        < TRY_CONVERT(DATE, TRIM(Order_Date), 23)
)
    THROW 50005, 'Return date precedes order date.', 1;

-- ============================================================
-- 5. INSERT VALIDATED RETURNS
-- ============================================================

BEGIN TRY
    BEGIN TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM raw.fact_returns)
    BEGIN
        INSERT INTO raw.fact_returns (
            Return_ID,
            Order_ID,
            Order_Date,
            Product_ID,
            Customer_ID,
            Region_ID,
            Return_Date,
            Return_Reason,
            Refund_Amount
        )
        SELECT
            TRIM(Return_ID),
            TRIM(Order_ID),
            CONVERT(DATE, TRIM(Order_Date), 23),
            TRIM(Product_ID),
            TRIM(Customer_ID),
            TRIM(Region_ID),
            CONVERT(DATE, TRIM(Return_Date), 23),
            TRIM(Return_Reason),
            CONVERT(DECIMAL(18,4), TRIM(Refund_Amount))
        FROM #Returns_Staging;
    END;

    IF (SELECT COUNT(*) FROM raw.fact_returns) <> 3163
        THROW 50006, 'Returns destination row count mismatch.', 1;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;

-- ============================================================
-- 6. FINAL RETURNS VALIDATION
-- ============================================================

SELECT
    COUNT(*) AS Total_Returns,
    COUNT(DISTINCT Return_ID) AS Unique_Return_IDs,
    COUNT(DISTINCT Order_ID) AS Unique_Returned_Orders,
    MIN(Return_Date) AS Minimum_Return_Date,
    MAX(Return_Date) AS Maximum_Return_Date,
    SUM(Refund_Amount) AS Total_Recorded_Refund
FROM raw.fact_returns;

-- Return records by sales order status
SELECT
    s.Order_Status,
    COUNT(*) AS Total_Returns,
    SUM(r.Refund_Amount) AS Total_Refund
FROM raw.fact_returns r
JOIN raw.fact_sales s
    ON r.Order_ID = s.Order_ID
GROUP BY s.Order_Status
ORDER BY s.Order_Status;

-- Reporting cutoff validation
SELECT
    COUNT(*) AS Total_Returns,
    SUM(
        CASE WHEN Return_Date > '2026-10-14'
        THEN 1 ELSE 0 END
    ) AS Future_Returns,
    SUM(
        CASE WHEN Return_Date <= '2026-10-14'
        THEN Refund_Amount ELSE 0 END
    ) AS Refund_As_Of_Cutoff,
    SUM(
        CASE WHEN Return_Date > '2026-10-14'
        THEN Refund_Amount ELSE 0 END
    ) AS Refund_After_Cutoff
FROM raw.fact_returns;

-- 7. Remove temporary staging table
DROP TABLE IF EXISTS #Returns_Staging;
GO






